#!/usr/bin/env python3
"""Tiny proxy that makes Inkling answer without reasoning in vLLM, the way Strata's reasoning_effort=none does:
for /v1/chat/completions it appends an empty assistant message and asks vLLM to continue it
(continue_final_message=true, add_generation_prompt=false), so the prompt ends in <|message_model|><|content_text|>
and the model starts the answer directly. Everything else is passed through unchanged.
Usage: nothink_proxy.py LISTEN_PORT UPSTREAM_URL"""
import json, sys, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

PORT, UP = int(sys.argv[1]), sys.argv[2].rstrip("/")


class H(BaseHTTPRequestHandler):
    def _fwd(self, body=None):
        h = {k: v for k, v in self.headers.items() if k.lower() in ("authorization", "content-type")}
        req = urllib.request.Request(UP + self.path, data=body, headers=h, method=self.command)
        try:
            r = urllib.request.urlopen(req, timeout=3600)
            code, data, ctype = r.status, r.read(), r.headers.get("Content-Type", "application/json")
        except urllib.error.HTTPError as e:
            code, data, ctype = e.code, e.read(), e.headers.get("Content-Type", "application/json")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self._fwd()

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.path.startswith("/v1/chat/completions"):
            try:
                j = json.loads(body)
                msgs = j.get("messages") or []
                if msgs and msgs[-1].get("role") != "assistant":
                    j["messages"] = msgs + [{"role": "assistant", "content": ""}]
                # a trailing assistant message (an empty one added here, or a prefix such as RULER's "The special
                # magic number ... is") is continued, never closed: the answer follows it directly
                j["continue_final_message"] = True
                j["add_generation_prompt"] = False
                j.pop("reasoning_effort", None)
                body = json.dumps(j).encode()
            except ValueError:
                pass
        self._fwd(body)

    def log_message(self, *a):
        pass


ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
