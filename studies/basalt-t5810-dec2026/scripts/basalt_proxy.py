#!/usr/bin/env python3
"""basalt_proxy.py: pass-through proxy to a basalt server (no key needed upstream).
- POST /v1/chat/completions: sets "model" to MODEL (basalt serves one model; BFCL sends gpt-4o-2024-11-20, Aider its profile
  name) and, if NONE=1, reasoning_effort="none" (our method: lm-eval / BFCL / Open WebUI tasks without reasoning).
- Streams the upstream response through unchanged (HTTP/1.0: the body ends when the connection closes).
Usage: [NONE=1] [MODEL=qwen4] basalt_proxy.py LISTEN_PORT UPSTREAM_URL"""
import json, os, sys, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

PORT, UP = int(sys.argv[1]), sys.argv[2].rstrip("/")
NONE = os.environ.get("NONE") == "1"
MODEL = os.environ.get("MODEL", "qwen4")


class H(BaseHTTPRequestHandler):
    def _fwd(self, body=None):
        h = {"Content-Type": self.headers.get("Content-Type", "application/json")}
        req = urllib.request.Request(UP + self.path, data=body, headers=h, method=self.command)
        try:
            r = urllib.request.urlopen(req, timeout=10800)
            code, ctype = r.status, r.headers.get("Content-Type", "application/json")
        except urllib.error.HTTPError as e:
            r, code, ctype = e, e.code, e.headers.get("Content-Type", "application/json")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Connection", "close")
        self.end_headers()
        while True:
            chunk = r.read1(65536) if hasattr(r, "read1") else r.read(65536)
            if not chunk:
                break
            self.wfile.write(chunk)
            self.wfile.flush()

    def do_GET(self):
        self._fwd()

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.path.startswith("/v1/chat/completions"):
            try:
                d = json.loads(body)
                d["model"] = MODEL
                if NONE:
                    d["reasoning_effort"] = "none"
                body = json.dumps(d).encode()
            except Exception:
                pass
        self._fwd(body)

    def log_message(self, *a):
        pass


ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
