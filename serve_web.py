from http.server import HTTPServer, BaseHTTPRequestHandler
import os

WEB_DIR = os.path.join(os.path.dirname(__file__), "build", "web")

class SPAHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        # Try to serve the requested file
        path = os.path.normpath(os.path.join(WEB_DIR, self.path.lstrip("/")))
        if not path.startswith(os.path.normpath(WEB_DIR) + os.sep) and path != os.path.normpath(WEB_DIR):
            self.send_response(403)
            self.end_headers()
            return
        if os.path.isfile(path):
            self.send_file(path)
        else:
            # Fall back to index.html for client-side routing
            self.send_file(os.path.join(WEB_DIR, "index.html"))

    def send_file(self, filepath):
        try:
            with open(filepath, "rb") as f:
                content = f.read()
            ext = os.path.splitext(filepath)[1].lower()
            mime_types = {
                ".html": "text/html",
                ".css": "text/css",
                ".js": "application/javascript",
                ".json": "application/json",
                ".png": "image/png",
                ".jpg": "image/jpeg",
                ".jpeg": "image/jpeg",
                ".svg": "image/svg+xml",
                ".ico": "image/x-icon",
                ".wasm": "application/wasm",
            }
            mime = mime_types.get(ext, "application/octet-stream")
            self.send_response(200)
            self.send_header("Content-Type", mime)
            self.end_headers()
            self.wfile.write(content)
        except Exception:
            self.send_response(404)
            self.end_headers()

    def send_file(self, filepath):
        try:
            with open(filepath, "rb") as f:
                content = f.read()
            ext = os.path.splitext(filepath)[1].lower()
            mime_types = {
                ".html": "text/html",
                ".css": "text/css",
                ".js": "application/javascript",
                ".json": "application/json",
                ".png": "image/png",
                ".jpg": "image/jpeg",
                ".jpeg": "image/jpeg",
                ".svg": "image/svg+xml",
                ".ico": "image/x-icon",
                ".wasm": "application/wasm",
            }
            mime = mime_types.get(ext, "application/octet-stream")
            self.send_response(200)
            self.send_header("Content-Type", mime)
            self.end_headers()
            self.wfile.write(content)
        except Exception:
            self.send_response(404)
            self.end_headers()

if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 8000), SPAHandler)
    print("Serving Flutter web app at http://localhost:8000")
    server.serve_forever()
