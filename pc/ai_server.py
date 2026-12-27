#!/usr/bin/env python3
"""IA no seu PC: python3 pc/ai_server.py

Baixa o modelo no Ollama e abre uma porta protegida por senha na frente dele.
O Ollama continua acessível só neste computador.
"""
import hmac, json, os, secrets, shutil, subprocess, sys, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

MODEL = os.environ.get("AI_MODEL", "hf.co/unsloth/SmolLM2-135M-Instruct-GGUF:Q4_K_M")
OLLAMA = os.environ.get("OLLAMA_URL", "http://127.0.0.1:11434")
PORT = int(os.environ.get("AI_PORT", "8790"))
TOKEN_FILE = Path(__file__).with_name("token.txt")

def load_token():
    token = os.environ.get("AI_PC_TOKEN", "").strip()
    if token:
        return token
    if not TOKEN_FILE.exists():
        TOKEN_FILE.touch(mode=0o600)
        TOKEN_FILE.write_text(secrets.token_urlsafe(32))
    return TOKEN_FILE.read_text().strip()

def make_handler(token, model=MODEL, ollama=OLLAMA):
    class Handler(BaseHTTPRequestHandler):
        def reply(self, status, body):
            data = json.dumps(body).encode()
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_POST(self):
            sent = self.headers.get("Authorization", "")
            if not hmac.compare_digest(sent.encode(), f"Bearer {token}".encode()):
                return self.reply(401, {"message": "não autorizado"})
            if self.path != "/chat":
                return self.reply(404, {"message": "rota não encontrada"})
            try:
                size = int(self.headers.get("Content-Length", 0))
                if not 0 < size <= 8192:
                    raise ValueError
                body = json.loads(self.rfile.read(size))
                payload = {
                    "model": model,  # o cliente não escolhe o modelo
                    "stream": False,
                    "keep_alive": "30m",
                    "options": {"num_predict": 200},
                    "messages": [
                        {"role": "system", "content": str(body["system"])},
                        {"role": "user", "content": str(body["prompt"])},
                    ],
                }
                if body.get("json"):
                    payload["format"] = "json"
            except (ValueError, KeyError, TypeError, AttributeError):
                return self.reply(400, {"message": "dados inválidos"})
            try:
                request = urllib.request.Request(
                    f"{ollama}/api/chat", json.dumps(payload).encode(),
                    {"Content-Type": "application/json"})
                with urllib.request.urlopen(request, timeout=60) as response:
                    text = json.load(response)["message"]["content"]
            except Exception as error:
                print("Ollama indisponível:", error, file=sys.stderr)
                return self.reply(502, {"message": "modelo indisponível"})
            self.reply(200, {"text": text})
    return Handler

if __name__ == "__main__":
    if not shutil.which("ollama"):
        sys.exit("Instale o Ollama (https://ollama.com/download) e rode de novo.")
    if subprocess.run(["ollama", "pull", MODEL]).returncode:
        sys.exit("Não consegui baixar o modelo. O Ollama está aberto?")
    server = ThreadingHTTPServer(("127.0.0.1", PORT), make_handler(load_token()))
    where = "variável AI_PC_TOKEN" if os.environ.get("AI_PC_TOKEN") else str(TOKEN_FILE)
    print(f"\nIA pronta em http://127.0.0.1:{PORT} ({MODEL})")
    print(f"Senha em: {where}")
    print(f"Em outro terminal: cloudflared tunnel --url http://127.0.0.1:{PORT}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
