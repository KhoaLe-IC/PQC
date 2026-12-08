#!/usr/bin/env python3
"""Bit-exact software reference for WOTS+ in SLH-DSA-SHAKE-128f (FIPS 205,
Algorithms 5-8) plus the accelerator's DMA frame format.

This is the golden model for the testbenches. It was written from the FIPS 205
algorithm text; it has NOT been cross-checked against the official KAT files.
Do that before quoting standards compliance (see REPORT.md).
"""
import hashlib

N = 16          # bytes
W = 16
LG_W = 4
LEN1 = 32
LEN2 = 3
LEN = LEN1 + LEN2

WOTS_HASH = 0
WOTS_PK = 1
WOTS_PRF = 5


def shake256(data: bytes, out_len: int) -> bytes:
    return hashlib.shake_256(data).digest(out_len)


class Adrs:
    """32-byte SHAKE (uncompressed) address; integer fields are big-endian."""

    def __init__(self, raw: bytes = bytes(32)):
        assert len(raw) == 32
        self.b = bytearray(raw)

    def copy(self):
        return Adrs(bytes(self.b))

    def _set(self, off, val):
        self.b[off:off + 4] = val.to_bytes(4, "big")

    def set_layer(self, v): self._set(0, v)

    def set_tree(self, v): self.b[4:16] = v.to_bytes(12, "big")

    def set_type_and_clear(self, t):
        self._set(16, t)
        self.b[20:32] = bytes(12)

    def set_keypair(self, v): self._set(20, v)

    def get_keypair(self): return int.from_bytes(self.b[20:24], "big")

    def set_chain(self, v): self._set(24, v)

    def set_hash(self, v): self._set(28, v)

    def bytes(self): return bytes(self.b)


def F(pk_seed, adrs, m):
    return shake256(pk_seed + adrs.bytes() + m, N)


def PRF(pk_seed, sk_seed, adrs):
    return shake256(pk_seed + adrs.bytes() + sk_seed, N)


def T_len(pk_seed, adrs, m):
    return shake256(pk_seed + adrs.bytes() + m, N)


def chain(x, i, s, pk_seed, adrs):
    tmp = x
    for j in range(i, i + s):
        adrs.set_hash(j)
        tmp = F(pk_seed, adrs, tmp)
    return tmp


def base_2b(x, b, out_len):
    i, bits, total, out = 0, 0, 0, []
    for _ in range(out_len):
        while bits < b:
            total = (total << 8) | x[i]
            i += 1
            bits += 8
        bits -= b
        out.append((total >> bits) & ((1 << b) - 1))
    return out


def digits_of(msg):
    """35 base-16 digits: 32 message nibbles + 3 checksum nibbles."""
    d = base_2b(msg, LG_W, LEN1)
    csum = sum(W - 1 - v for v in d)
    csum <<= (8 - (LEN2 * LG_W) % 8) % 8
    d += base_2b(csum.to_bytes((LEN2 * LG_W + 7) // 8, "big"), LG_W, LEN2)
    return d


def wots_pkgen(sk_seed, pk_seed, adrs):
    sk_adrs = adrs.copy()
    sk_adrs.set_type_and_clear(WOTS_PRF)
    sk_adrs.set_keypair(adrs.get_keypair())
    tmp = b""
    for i in range(LEN):
        sk_adrs.set_chain(i)
        sk = PRF(pk_seed, sk_seed, sk_adrs)
        adrs.set_chain(i)
        tmp += chain(sk, 0, W - 1, pk_seed, adrs)
    pk_adrs = adrs.copy()
    pk_adrs.set_type_and_clear(WOTS_PK)
    pk_adrs.set_keypair(adrs.get_keypair())
    return T_len(pk_seed, pk_adrs, tmp)


def wots_sign(msg, sk_seed, pk_seed, adrs):
    d = digits_of(msg)
    sk_adrs = adrs.copy()
    sk_adrs.set_type_and_clear(WOTS_PRF)
    sk_adrs.set_keypair(adrs.get_keypair())
    sig = []
    for i in range(LEN):
        sk_adrs.set_chain(i)
        sk = PRF(pk_seed, sk_seed, sk_adrs)
        adrs.set_chain(i)
        sig.append(chain(sk, 0, d[i], pk_seed, adrs))
    return sig


def wots_pk_from_sig(sig, msg, pk_seed, adrs):
    d = digits_of(msg)
    tmp = b""
    for i in range(LEN):
        adrs.set_chain(i)
        tmp += chain(sig[i], d[i], W - 1 - d[i], pk_seed, adrs)
    pk_adrs = adrs.copy()
    pk_adrs.set_type_and_clear(WOTS_PK)
    pk_adrs.set_keypair(adrs.get_keypair())
    return T_len(pk_seed, pk_adrs, tmp)


def base_adrs(layer, tree, keypair):
    a = Adrs()
    a.set_layer(layer)
    a.set_tree(tree)
    a.set_type_and_clear(WOTS_HASH)
    a.set_keypair(keypair)
    return a


MODE_PKGEN, MODE_SIGN, MODE_PK_FROM_SIG = 0, 1, 2


def job_frame(mode, pk_seed, adrs, msg, sk_seed=None, sig=None):
    """DMA input frame: 80 bytes (PKGEN/SIGN) or 624 bytes (PK_FROM_SIG)."""
    f = pk_seed + adrs.bytes() + msg
    f += b"".join(sig) if mode == MODE_PK_FROM_SIG else sk_seed
    assert len(f) == (624 if mode == MODE_PK_FROM_SIG else 80)
    return f


def job_output(mode, sk_seed, pk_seed, adrs, msg, sig=None):
    """Expected DMA output: 16-byte PK, or 560-byte signature for SIGN."""
    if mode == MODE_PKGEN:
        return wots_pkgen(sk_seed, pk_seed, adrs.copy())
    if mode == MODE_SIGN:
        return b"".join(wots_sign(msg, sk_seed, pk_seed, adrs.copy()))
    return wots_pk_from_sig(sig, msg, pk_seed, adrs.copy())


if __name__ == "__main__":
    print(shake256(b"abc", 16).hex())  # 483366601360a8771c6863080cc4114d
    import os
    sk, pk = os.urandom(16), os.urandom(16)
    a = base_adrs(3, 0x1234, 5)
    m = os.urandom(16)
    s = wots_sign(m, sk, pk, a.copy())
    assert wots_pk_from_sig(s, m, pk, a.copy()) == wots_pkgen(sk, pk, a.copy())
    print("pkgen == pk_from_sig(sign): OK")
