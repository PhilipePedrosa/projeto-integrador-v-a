import hashlib
import hmac
import re

_NONCE = re.compile(r'\d{13}\.[A-Za-z0-9_-]{43}')


def sign(nonce, key):
    return hmac.new(key, nonce.encode(), hashlib.sha256).hexdigest()


def valid_nonce(nonce):
    return nonce is not None and _NONCE.fullmatch(nonce) is not None
