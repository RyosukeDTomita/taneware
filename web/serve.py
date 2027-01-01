"""public/ を配信する開発用サーバー。

`python3 -m http.server` は Cache-Control を付けないため、ビルドし直しても
ブラウザが古い pip.js などを使い続けることがある。毎回取り直させる。
"""

from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class NoCacheHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


if __name__ == "__main__":
    public = Path(__file__).parent / "public"
    handler = partial(NoCacheHandler, directory=str(public))
    print("http://127.0.0.1:8000/")
    ThreadingHTTPServer(("127.0.0.1", 8000), handler).serve_forever()
