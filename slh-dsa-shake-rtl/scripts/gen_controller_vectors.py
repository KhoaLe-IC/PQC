#!/usr/bin/env python3
"""Vectors for controller scheduling tests; endpoints are synthetic, not WOTS hashes."""
import hashlib
import importlib.util
from pathlib import Path

spec = importlib.util.spec_from_file_location('wots_ref', Path(__file__).with_name('wots_ref.py'))
reference = importlib.util.module_from_spec(spec)
spec.loader.exec_module(reference)
digits_of = reference.digits_of


def generate():
    target = Path(__file__).resolve().parents[1] / 'sim' / 'vectors'
    target.mkdir(exist_ok=True)
    groups = {name: [] for name in ('slots', 'digits', 'endpoints', 'stream', 'pk')}
    for job in range(6):
        def sample(label, size):
            return hashlib.shake_256(f'controller-test/{job}/{label}'.encode()).digest(size)
        seed, secret, msg, adrs = sample('pk.seed', 16), sample('sk.seed', 16), sample('msg', 16), sample('adrs', 32)
        sig = [sample(f'sig/{i}', 16) for i in range(35)]
        endpoints = [sample(f'endpoint/{i}', 16) for i in range(35)]
        slots = [seed, adrs[:16], adrs[16:], msg] + (sig if job % 3 == 2 else [secret] + [bytes(16)] * 34)
        pk_adrs = adrs[:16] + (1).to_bytes(4, 'big') + adrs[20:24] + bytes(8)
        stream = seed + pk_adrs + b''.join(endpoints)
        groups['slots'].extend(slots)
        groups['digits'].extend(bytes([v]) for v in digits_of(msg))
        groups['endpoints'].extend(endpoints)
        groups['stream'].extend(stream[i:i+8] for i in range(0, 608, 8))
        groups['pk'].append(hashlib.shake_256(stream).digest(16))
    for name, entries in groups.items():
        # Packed RTL byte zero is in the least significant bits.
        (target / f'controller_{name}.memh').write_text(''.join(x[::-1].hex() + '\n' for x in entries))
    print('Generated six controller jobs (two per mode).')


if __name__ == '__main__':
    generate()
