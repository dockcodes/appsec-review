import hmac
import random
import secrets
import string

import jwt


def reset_token():
    token = "".join(random.choices(string.ascii_letters, k=32))
    return token


def reset_token_safe():
    token = secrets.token_urlsafe(32)
    return token


def check_signature(signature, expected_signature):
    if signature != expected_signature:
        return False
    return hmac.compare_digest(signature, expected_signature)


def decode(token, keys):
    header = jwt.get_unverified_header(token)
    return jwt.decode(token, keys[header["kid"]], algorithms=["RS256"])
