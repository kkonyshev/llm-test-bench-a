#!/usr/bin/env python3
"""inject_proxy.py: fed_proxy.py that also sets reasoning_effort=none. fed_proxy.py: prefix_proxy.py that also sends the upstream key from KEY_FILE_UP. prefix_proxy.py (variant of nothink_proxy.py: continues only an assistant prefix). Original: tiny proxy that makes Inkling answer without reasoning in vLLM, the way Strata's reasoning_effort=none does:
for /v1/chat/completions it appends an empty assistant message and asks vLLM to continue it
(continue_final_message=true, add_generation_prompt=false), so the prompt ends in <|message_model|><|content_text|>
and the model starts the answer directly. Everything else is passed through unchanged.
Usage: nothink_proxy.py LISTEN_PORT UPSTREAM_URL"""
import json, sys, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

PORT, UP = int(sys.argv[1]), sys.argv[2].rstrip("/")
import os
UPKEY = open(os.environ["KEY_FILE_UP"]).readline().strip()


class H(BaseHTTPRequestHandler):
    def _fwd(self, body=None):
        h = {k: v for k, v in self.headers.items() if k.lower() in ("authorization", "content-type")}
        h["Authorization"] = "Bearer " + UPKEY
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
                # only a trailing assistant PREFIX (RULER's "The special magic number ... is") is continued, never
                # closed; ordinary requests pass unchanged (thinking is switched off by the server's template kwargs)
                j.setdefault("reasoning_effort", "none")
                if msgs and msgs[-1].get("role") == "assistant":
                    j["continue_final_message"] = True
                    j["add_generation_prompt"] = False
                body = json.dumps(j).encode()
            except ValueError:
                pass
        self._fwd(body)

    def log_message(self, *a):
        pass


ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
