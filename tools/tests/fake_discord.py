#!/usr/bin/env python3
"""Um Discord de mentira para testar o login sem internet.

    python3 tools/tests/fake_discord.py 24599
    servidor: -- --server --discord-api=http://127.0.0.1:24599
    cliente:  -- --net-bot --discord-code=usuario1001

Aceita qualquer código que termine em números (viram o id da conta) e
recusa os outros, como o Discord recusaria um código inventado.
"""
import json
import re
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        form = parse_qs(self.rfile.read(int(self.headers.get("Content-Length", 0))).decode())
        code = form.get("code", [""])[0]
        ok = self.path == "/oauth2/token" and form.get("code_verifier") and form.get("redirect_uri") \
            and form.get("client_id") and re.search(r"\d{5,}$", code)
        print("token", code, "ok" if ok else "recusado", "segredo" if form.get("client_secret") else "sem segredo", flush=True)
        if ok:
            self._send(200, {"access_token": "passe-" + code, "token_type": "Bearer"})
        else:
            self._send(400, {"error": "invalid_grant"})

    def do_GET(self):
        token = self.headers.get("Authorization", "").removeprefix("Bearer passe-")
        found = re.search(r"\d{5,}$", token)
        if self.path == "/users/@me" and found:
            self._send(200, {"id": found.group(0), "username": "teste"})
        else:
            self._send(401, {"message": "401: Unauthorized"})

    def log_message(self, *_):
        pass


HTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 24599), Handler).serve_forever()
