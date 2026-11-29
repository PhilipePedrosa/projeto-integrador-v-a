import unittest
import urllib.error
import urllib.request

from conecta_station.server import StationServer
from conecta_station.signature import sign

KEY = b'shared-station-key'
NONCE = '1792630800000.' + 'A' * 43


def get(server, path):
    url = f'http://127.0.0.1:{server.port}{path}'
    with urllib.request.urlopen(url, timeout=2) as response:
        return response.status, response.read().decode()


class StationServerTest(unittest.TestCase):
    def setUp(self):
        self.server = StationServer(KEY, port=0)

    def tearDown(self):
        self.server.stop()

    def test_answers_the_challenge_with_the_signature_of_the_nonce(self):
        self.server.start()

        self.assertEqual(get(self.server, f'/challenge?nonce={NONCE}'), (200, sign(NONCE, KEY)))

    def test_refuses_an_invalid_nonce(self):
        self.server.start()

        with self.assertRaises(urllib.error.HTTPError) as error:
            get(self.server, '/challenge?nonce=123')
        self.assertEqual(error.exception.code, 400)

    def test_answers_404_to_any_other_path(self):
        self.server.start()

        with self.assertRaises(urllib.error.HTTPError) as error:
            get(self.server, '/')
        self.assertEqual(error.exception.code, 404)

    def test_stops_answering_when_it_is_off(self):
        self.server.start()
        port = self.server.port
        self.server.stop()

        self.assertFalse(self.server.running)
        with self.assertRaises(urllib.error.URLError):
            urllib.request.urlopen(f'http://127.0.0.1:{port}/challenge?nonce={NONCE}', timeout=1)

    def test_starts_again_after_it_was_stopped(self):
        self.server.start()
        self.server.stop()
        self.server.start()

        self.assertTrue(self.server.running)
        self.assertEqual(get(self.server, f'/challenge?nonce={NONCE}')[0], 200)
