import json, threading, unittest, urllib.error, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import ai_server

class FakeOllama(BaseHTTPRequestHandler):
    seen = None
    def do_POST(self):
        FakeOllama.seen = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        data = json.dumps({"message": {"content": "oi"}}).encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    def log_message(self, *_): pass

def start(handler):
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_port}"

class Test(unittest.TestCase):
    def test_senha_e_repasse(self):
        fake, fake_url = start(FakeOllama)
        handler = ai_server.make_handler("segredo", "modelo", fake_url)
        handler.log_message = lambda *_: None
        server, url = start(handler)
        def call(token):
            body = json.dumps({"system": "s", "prompt": "p", "json": True, "model": "outro"}).encode()
            request = urllib.request.Request(f"{url}/chat", body, {"Authorization": f"Bearer {token}"})
            with urllib.request.urlopen(request) as response:
                return json.load(response)
        with self.assertRaises(urllib.error.HTTPError) as error:
            call("errada")
        self.assertEqual(error.exception.code, 401)
        error.exception.close()
        self.assertEqual(call("segredo"), {"text": "oi"})
        self.assertEqual(FakeOllama.seen["model"], "modelo")
        self.assertEqual(FakeOllama.seen["format"], "json")
        for s in (server, fake):
            s.shutdown(); s.server_close()

if __name__ == "__main__":
    unittest.main()
