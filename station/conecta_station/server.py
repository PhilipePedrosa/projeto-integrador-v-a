import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

from conecta_station.signature import sign, valid_nonce


class StationServer:
    def __init__(self, key, port=80):
        self._key = key
        self._port = port
        self._http = None

    @property
    def running(self):
        return self._http is not None

    @property
    def port(self):
        return self._http.server_address[1]

    def start(self):
        if self.running:
            return
        self._http = ThreadingHTTPServer(('', self._port), self._handler())
        threading.Thread(target=self._http.serve_forever, daemon=True).start()

    def stop(self):
        if not self.running:
            return
        self._http.shutdown()
        self._http.server_close()
        self._http = None

    def _handler(self):
        key = self._key

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                url = urlsplit(self.path)
                nonce = parse_qs(url.query).get('nonce', [None])[0]
                if url.path != '/challenge':
                    self._answer(404)
                elif not valid_nonce(nonce):
                    self._answer(400)
                else:
                    self._answer(200, sign(nonce, key))

            def _answer(self, status, body=''):
                data = body.encode()
                self.send_response(status)
                self.send_header('Content-Type', 'text/plain; charset=utf-8')
                self.send_header('Content-Length', str(len(data)))
                self.end_headers()
                self.wfile.write(data)

            def log_message(self, *args):
                pass

        return Handler
