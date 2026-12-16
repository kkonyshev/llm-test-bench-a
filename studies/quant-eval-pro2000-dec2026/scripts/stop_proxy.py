#!/usr/bin/env python3
"""stop_proxy.py: lm-eval -> llama.cpp proxy for reasoning models (gpt-oss).
llama.cpp matches the request's `stop` strings against the WHOLE generated text, reasoning included: lm-eval's stop words
("Задача:", "Question:") appear in gpt-oss's reasoning when it quotes the task, so generation ended inside the reasoning
and the answer came back empty (21-71 % of answers). This proxy removes `stop` from the request and applies the stop strings
to the final answer (message.content) only, as lm-eval intends. Non-streaming chat completions only.
Usage: KEY_FILE_UP=key python3 stop_proxy.py LISTEN_PORT UPSTREAM_URL"""
import json, os, sys, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT, UP = int(sys.argv[1]), sys.argv[2].rstrip("/")
KEY = open(os.environ["KEY_FILE_UP"]).readline().strip()


class H(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        stop = body.pop("stop", None) or []
        if isinstance(stop, str):
            stop = [stop]
        rq = urllib.request.Request(UP + self.path, json.dumps(body).encode(),
                                    {"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(rq, timeout=3600) as r:
                d = json.load(r); code = r.status
        except urllib.error.HTTPError as e:
            d = {"error": e.read().decode(errors="replace")}; code = e.code
        for c in d.get("choices") or []:
            t = (c.get("message") or {}).get("content") or ""
            cut = min([t.find(s) for s in stop if s and t.find(s) >= 0] or [len(t)])
            if cut < len(t):
                c["message"]["content"] = t[:cut]
        out = json.dumps(d).encode()
        self.send_response(code); self.send_header("Content-Type", "application/json"); self.send_header("Content-Length", str(len(out)))
        self.end_headers(); self.wfile.write(out)

    def log_message(self, *a):
        pass


ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
