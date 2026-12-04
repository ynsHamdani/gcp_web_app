from __future__ import annotations

"""Stable, reversible public identifiers for numeric GCP primary keys.

The database keeps its existing BIGINT identity. This module maps that value
one-to-one to a readable public code without a database lookup table or an
additional runtime dependency.

The transform is a permutation of the 64-bit integer space: XOR, multiplication
by an odd integer modulo 2**64, and addition. Each operation is reversible, so
two different primary keys cannot produce the same encoded body. A short keyed
checksum catches most accidental typing errors. This is identifier obfuscation,
not encryption or an authorization mechanism.
"""

import hashlib
import hmac


_PUBLIC_PREFIX = "GCP-X"
_ALPHABET = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
_BASE = len(_ALPHABET)
_MASK_64 = (1 << 64) - 1
_MAX_BIGINT = (1 << 63) - 1

# This versioned, fixed application salt is deliberately stable. Changing it
# would change every displayed GCP code, so it must not be rotated in place.
_KEY = hashlib.blake2b(
    b"gcp-web-app:public-gcp-id:v1",
    digest_size=32,
    person=b"gcp-public-id",
).digest()
_XOR_MASK = int.from_bytes(_KEY[0:8], "big")
_MULTIPLIER = int.from_bytes(_KEY[8:16], "big") | 1  # Odd => invertible mod 2**64.
_ADDEND = int.from_bytes(_KEY[16:24], "big")
_MULTIPLIER_INVERSE = pow(_MULTIPLIER, -1, 1 << 64)


def _encode_base58(number: int) -> str:
    if number == 0:
        return _ALPHABET[0]

    characters: list[str] = []
    while number:
        number, remainder = divmod(number, _BASE)
        characters.append(_ALPHABET[remainder])
    return "".join(reversed(characters))


def _decode_base58(value: str) -> int:
    if not value:
        raise ValueError("The GCP public ID has no encoded value.")

    lookup = {character: index for index, character in enumerate(_ALPHABET)}
    number = 0
    for character in value:
        try:
            digit = lookup[character]
        except KeyError as exc:
            raise ValueError("The GCP public ID contains an invalid character.") from exc
        number = number * _BASE + digit
        if number > _MASK_64:
            raise ValueError("The GCP public ID is outside the supported range.")
    return number


def _checksum(primary_key: int, encoded_number: int) -> str:
    payload = primary_key.to_bytes(8, "big") + encoded_number.to_bytes(8, "big")
    digest = hashlib.blake2s(payload, key=_KEY, digest_size=4).digest()
    value = int.from_bytes(digest, "big") % (_BASE * _BASE)
    return _ALPHABET[value // _BASE] + _ALPHABET[value % _BASE]


def encode_gcp_public_id(primary_key: int) -> str:
    """Return the stable public code for a positive PostgreSQL BIGINT key."""

    if isinstance(primary_key, bool) or not isinstance(primary_key, int):
        raise TypeError("GCP primary key must be an integer.")
    if not 1 <= primary_key <= _MAX_BIGINT:
        raise ValueError("GCP primary key must be a positive PostgreSQL BIGINT.")

    encoded_number = (
        ((primary_key ^ _XOR_MASK) * _MULTIPLIER + _ADDEND) & _MASK_64
    )
    body = _encode_base58(encoded_number)
    return f"{_PUBLIC_PREFIX}{body}{_checksum(primary_key, encoded_number)}"


def decode_gcp_public_id(public_id: str) -> int:
    """Decode a public GCP code to its original positive database key."""

    if not isinstance(public_id, str):
        raise TypeError("GCP public ID must be a string.")

    value = public_id.strip()
    if len(value) <= len(_PUBLIC_PREFIX) + 2 or value[:len(_PUBLIC_PREFIX)].upper() != _PUBLIC_PREFIX:
        raise ValueError("Invalid GCP public ID prefix or length.")

    payload = value[len(_PUBLIC_PREFIX):]
    body, supplied_checksum = payload[:-2], payload[-2:]
    encoded_number = _decode_base58(body)

    # Reject non-canonical representations (for example, extra leading zeroes).
    if _encode_base58(encoded_number) != body:
        raise ValueError("The GCP public ID is not in canonical form.")

    unmixed = ((encoded_number - _ADDEND) * _MULTIPLIER_INVERSE) & _MASK_64
    primary_key = unmixed ^ _XOR_MASK
    if not 1 <= primary_key <= _MAX_BIGINT:
        raise ValueError("The GCP public ID does not represent a valid primary key.")

    expected_checksum = _checksum(primary_key, encoded_number)
    if not hmac.compare_digest(supplied_checksum, expected_checksum):
        raise ValueError("The GCP public ID checksum is invalid.")

    return primary_key
