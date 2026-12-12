#!/usr/bin/env python3
"""Transparent logging proxy in front of a Strata server (OpenAI /v1/chat/completions and Anthropic /v1/messages).

Usage: strata_log_proxy.py --listen 127.0.0.1:8090 --upstream http://127.0.0.1:8081 --key-file KEY --log logs/requests.jsonl
Clients may send any key: the proxy replaces it with the upstream key (never logged). Streaming responses are passed
through chunk by chunk; for OpenAI streams it asks for the usage chunk (stream_options.include_usage).
Each request appends one JSON line: time, run tag (first line of <proxy dir>/run_tag, read per request), path, model,
stream, status, prompt / completion / cached tokens, seconds to the first generated token (first byte for non-streamed replies), total seconds, decode tok/s."""
import argparse, http.client, json, os, sys, threading, time, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
TAG_FILE = os.path.join(HERE, "run_tag")
HOP = {"connection", "keep-alive", "proxy-authenticate", "proxy-authorization", "te", "trailers", "transfer-encoding",
       "upgrade", "host", "content-length", "authorization", "x-api-key"}
LOCK = threading.Lock()


def run_tag():
    try:
        with open(TAG_FILE) as f:
            return f.readline().strip() or "untagged"
    except OSError:
        return "untagged"


def first_token(obj):
    """True for a stream event that carries generated text (answer or reasoning)."""
    if not isinstance(obj, dict):
        return False
    if obj.get("type") == "content_block_delta":
        return True
    for c in obj.get("choices") or []:
        d = c.get("delta") or {}
        if d.get("content") or d.get("reasoning_content") or d.get("reasoning") or d.get("tool_calls"):
            return True
    return False


def usage_from(obj, acc):
    """Collect token counts from an OpenAI or Anthropic response object or stream event into acc."""
    if not isinstance(obj, dict):
        return
    tm = obj.get("timings")  # Strata / llama.cpp server timings: exact prompt and generation time, drafts
    if isinstance(tm, dict):
        for src, dst in (("prompt_ms", "prompt_ms"), ("predicted_ms", "gen_ms"), ("draft_n", "draft_n"),
                         ("draft_n_accepted", "draft_ok")):
            if isinstance(tm.get(src), (int, float)):
                acc[dst] = tm[src]
    u = obj.get("usage")
    if obj.get("type") == "message_start":
        u = (obj.get("message") or {}).get("usage")
    if isinstance(u, dict):
        for src, dst in (("prompt_tokens", "prompt"), ("completion_tokens", "completion"), ("output_tokens", "completion"),
                         ("cache_read_input_tokens", "cached")):
            if isinstance(u.get(src), int):
                acc[dst] = u[src]
        if isinstance(u.get("input_tokens"), int):  # Anthropic: the prompt is split into new, cache-written and cache-read parts
            acc["prompt"] = sum(u.get(k) or 0 for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"))
        r = u.get("completion_tokens_details")
        if isinstance(r, dict) and isinstance(r.get("reasoning_tokens"), int):
            acc["reasoning"] = r["reasoning_tokens"]
        d = u.get("prompt_tokens_details")
        if isinstance(d, dict) and isinstance(d.get("cached_tokens"), int):
            acc["cached"] = d["cached_tokens"]


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def _forward(self):
        up = self.server.upstream
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n) if n else b""
        req = {}
        if body and self.path.split("?")[0].endswith(("/chat/completions", "/messages")):
            try:
                req = json.loads(body)
                if req.get("stream") and self.path.split("?")[0].endswith("/chat/completions"):
                    req.setdefault("stream_options", {})["include_usage"] = True
                body = json.dumps(req).encode()
            except ValueError:
                req = {}
        headers = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
        headers["Authorization"] = "Bearer " + self.server.key
        headers["x-api-key"] = self.server.key
        headers["Content-Length"] = str(len(body))
        t0 = time.time()
        conn = http.client.HTTPConnection(up.hostname, up.port or 80, timeout=self.server.timeout_s)
        acc, ttfb, ttft, status = {}, None, None, 0
        try:
            conn.request(self.command, up.path.rstrip("/") + self.path, body=body if body else None, headers=headers)
            resp = conn.getresponse()
            status = resp.status
            self.send_response(resp.status)
            for k, v in resp.getheaders():
                if k.lower() not in HOP:
                    self.send_header(k, v)
            self.send_header("Transfer-Encoding", "chunked")
            self.send_header("Connection", "close")
            self.end_headers()
            buf, whole = b"", []
            while True:
                chunk = resp.read1(65536) if hasattr(resp, "read1") else resp.read(65536)
                if not chunk:
                    break
                if ttfb is None:
                    ttfb = time.time() - t0
                self.wfile.write(b"%x\r\n%s\r\n" % (len(chunk), chunk))
                self.wfile.flush()
                if req.get("stream"):
                    buf += chunk
                    while b"\n" in buf:
                        line, buf = buf.split(b"\n", 1)
                        line = line.strip()
                        if line.startswith(b"data:"):
                            try:
                                ev = json.loads(line[5:].strip())
                            except ValueError:
                                continue
                            if ttft is None and first_token(ev):
                                ttft = time.time() - t0
                            usage_from(ev, acc)
                else:
                    whole.append(chunk)
            self.wfile.write(b"0\r\n\r\n")
            if whole:
                try:
                    usage_from(json.loads(b"".join(whole)), acc)
                except ValueError:
                    pass
        except Exception as e:  # upstream down or client gone: report it, keep the proxy alive
            acc["error"] = type(e).__name__ + ": " + str(e)[:200]
            if not status:
                try:
                    self.send_error(502, "upstream error")
                except Exception:
                    pass
        finally:
            conn.close()
        total = time.time() - t0
        if req:
            rec = {"ts": time.strftime("%Y-%m-%dT%H:%M:%S"), "tag": run_tag(), "path": self.path.split("?")[0],
                   "model": req.get("model"), "stream": bool(req.get("stream")), "status": status,
                   "prompt": acc.get("prompt"), "completion": acc.get("completion"), "cached": acc.get("cached"),
                   "ttft_s": round(ttft if ttft is not None else ttfb, 3) if (ttft or ttfb) is not None else None,
                   "total_s": round(total, 3)}
            start = ttft if ttft is not None else ttfb
            if acc.get("completion") and start is not None and total - start > 0.05:
                rec["decode_tps"] = round(acc["completion"] / (total - start), 1)
            if acc.get("prompt") and start:
                rec["prefill_tps"] = round((acc["prompt"] - (acc.get("cached") or 0)) / start, 1)
            for k in ("reasoning", "prompt_ms", "gen_ms", "draft_n", "draft_ok"):
                if acc.get(k) is not None:
                    rec[k] = acc[k]
            if acc.get("gen_ms") and acc.get("completion"):  # server timings beat wall-clock estimates
                rec["decode_tps"] = round(acc["completion"] / (acc["gen_ms"] / 1000.0), 1)
            if acc.get("prompt_ms") and acc.get("prompt"):
                rec["prefill_tps"] = round((acc["prompt"] - (acc.get("cached") or 0)) / max(acc["prompt_ms"] / 1000.0, 1e-3), 1)
            if acc.get("error"):
                rec["error"] = acc["error"]
            with LOCK, open(self.server.log_path, "a") as f:
                f.write(json.dumps(rec, ensure_ascii=False) + "\n")

    do_GET = do_POST = do_DELETE = _forward


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--listen", default="127.0.0.1:8090")
    ap.add_argument("--upstream", default="http://127.0.0.1:8081")
    ap.add_argument("--key-file", required=True)
    ap.add_argument("--log", default=os.path.join(HERE, "..", "logs", "requests.jsonl"))
    ap.add_argument("--timeout", type=float, default=3600)
    a = ap.parse_args()
    host, port = a.listen.rsplit(":", 1)
    srv = ThreadingHTTPServer((host, int(port)), Handler)
    srv.daemon_threads = True
    srv.upstream = urllib.parse.urlparse(a.upstream)
    srv.key = open(a.key_file).readline().strip()
    srv.log_path = os.path.abspath(a.log)
    srv.timeout_s = a.timeout
    os.makedirs(os.path.dirname(srv.log_path), exist_ok=True)
    print("proxy %s -> %s, log %s" % (a.listen, a.upstream, srv.log_path), flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
