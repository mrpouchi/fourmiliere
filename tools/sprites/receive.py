"""Tiny local receiver: the Gemini page POSTs each generated image here (localhost only).
Usage: python3 -I tools/sprites/receive.py <out_dir> [port]
POST /<name> with the image bytes saves <out_dir>/<name>.
"""
import os, re, sys
from http.server import BaseHTTPRequestHandler, HTTPServer

OUT = sys.argv[1]
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 8777

class H(BaseHTTPRequestHandler):
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Private-Network", "true")

    def do_OPTIONS(self):
        self.send_response(204); self._cors(); self.end_headers()

    def do_POST(self):
        name = re.sub(r"[^a-zA-Z0-9_.-]", "", self.path.strip("/")) or "image.png"
        data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(data)
        self.send_response(200); self._cors(); self.end_headers()
        self.wfile.write(b"saved")

HTTPServer(("127.0.0.1", PORT), H).serve_forever()
