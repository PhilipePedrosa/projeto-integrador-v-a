import unittest

from conecta_station.signature import sign, valid_nonce

NONCE = '1792630800000.' + 'A' * 43


class SignatureTest(unittest.TestCase):
    def test_signs_with_hmac_sha256_in_lowercase_hexadecimal(self):
        # RFC 4231, test case 2
        self.assertEqual(
            sign('what do ya want for nothing?', b'Jefe'),
            '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843',
        )

    def test_accepts_the_timestamp_and_the_32_random_bytes(self):
        self.assertTrue(valid_nonce(NONCE))

    def test_refuses_any_other_nonce(self):
        for nonce in (None, '', '123', '1792630800000.' + 'A' * 42, 'abc.' + 'A' * 43):
            self.assertFalse(valid_nonce(nonce), nonce)
