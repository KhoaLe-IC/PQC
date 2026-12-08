#!/usr/bin/env python3
"""Generate $readmemh vector files for the testbenches into sim/vectors/.

Packing convention (same as the RTL): byte 0 of a byte string is the least
significant byte of every bus word / beat / 128-bit entry.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wots_ref as R  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sim", "vectors")
SEED = 20261024


def le_int(b: bytes) -> int:
    return int.from_bytes(b, "little")


def words(b: bytes, nbytes: int):
    b = b + bytes((-len(b)) % nbytes)
    return [le_int(b[i:i + nbytes]) for i in range(0, len(b), nbytes)]


def write_memh(name, values, hex_digits):
    with open(os.path.join(OUT, name), "w") as f:
        for v in values:
            f.write(f"{v:0{hex_digits}x}\n")


def gen_shake(rng):
    lens = [0, 1, 7, 8, 63, 64, 65, 127, 128, 134, 135, 136, 137, 143, 271,
            272, 273, 407, 408, 608, 1000]
    lens += [rng.randrange(0, 700) for _ in range(20)]
    outs = [16, 1, 5, 8, 9, 31, 32]
    cases, msg_words, exp_words = [], [], []
    for k, ln in enumerate(lens):
        out_len = outs[k % len(outs)]
        msg = bytes(rng.randrange(256) for _ in range(ln))
        exp = R.shake256(msg, (out_len + 7) // 8 * 8)
        cases.append((ln << 48) | (out_len << 40) | (len(msg_words) << 20) | len(exp_words))
        msg_words += words(msg, 8)
        exp_words += words(exp, 8)
    write_memh("shake_case.memh", cases, 16)
    write_memh("shake_msg.memh", msg_words or [0], 16)
    write_memh("shake_exp.memh", exp_words, 16)
    return len(cases)


def gen_base_w(rng):
    msgs = [bytes(16), b"\xff" * 16, b"\xa5" * 16, bytes(range(16))]
    msgs += [bytes(rng.randrange(256) for _ in range(16)) for _ in range(28)]
    dig = []
    for m in msgs:
        d = R.digits_of(m)
        dig.append(sum(v << (4 * i) for i, v in enumerate(d)))
    write_memh("bw_msg.memh", [le_int(m) for m in msgs], 32)
    write_memh("bw_dig.memh", dig, 35)
    return len(msgs)


def gen_lane(rng):
    """7 lines per case: seed, adrs_lo, adrs_hi, value, meta, sk_seed, expected.
    meta = chain | start << 8 | steps << 16 | prf << 24."""
    lines, n = [], 0
    combos = [(0, 0, 0), (0, 1, 0), (14, 1, 0), (0, 15, 0), (3, 12, 0), (15, 0, 0),
              (7, 0, 0), (1, 14, 0)]
    combos += [(s, rng.randrange(0, 16 - s), 0) for s in (rng.randrange(16) for _ in range(6))]
    # PRF first (PKGEN / SIGN): start is always 0; steps 0 = SIGN with digit 0
    combos += [(0, 0, 1), (0, 1, 1), (0, 15, 1), (0, 9, 1)]
    for start, steps, prf in combos:
        pk_seed = bytes(rng.randrange(256) for _ in range(16))
        sk_seed = bytes(rng.randrange(256) for _ in range(16))
        a = R.base_adrs(rng.randrange(22), rng.randrange(1 << 40), rng.randrange(8))
        ch = rng.randrange(R.LEN)
        x = bytes(rng.randrange(256) for _ in range(16))
        if prf:
            sk_adrs = a.copy()
            sk_adrs.set_type_and_clear(R.WOTS_PRF)
            sk_adrs.set_keypair(a.get_keypair())
            sk_adrs.set_chain(ch)
            x0 = R.PRF(pk_seed, sk_seed, sk_adrs)
        else:
            x0 = x
        aa = a.copy()
        aa.set_chain(ch)
        exp = R.chain(x0, start, steps, pk_seed, aa)
        meta = ch | (start << 8) | (steps << 16) | (prf << 24)
        lines += [le_int(pk_seed), le_int(a.bytes()[:16]), le_int(a.bytes()[16:]),
                  le_int(x), meta, le_int(sk_seed), le_int(exp)]
        n += 1
    write_memh("lane_vec.memh", lines, 32)
    return n


MODE_FILES = {R.MODE_PKGEN: "pkgen", R.MODE_SIGN: "sign", R.MODE_PK_FROM_SIG: "pfs"}


def gen_system(rng, njobs):
    """One batch per mode: sys_<mode>_in.memh / sys_<mode>_exp.memh (32-bit words)."""
    msgs = [bytes(16), b"\xff" * 16, b"\xa5" * 16]
    for mode, name in MODE_FILES.items():
        frames, exps = b"", b""
        for j in range(njobs):
            sk = bytes(rng.randrange(256) for _ in range(16))
            pk_seed = bytes(rng.randrange(256) for _ in range(16))
            a = R.base_adrs(rng.randrange(22), rng.randrange(1 << 40), rng.randrange(8))
            m = msgs[j] if j < len(msgs) else bytes(rng.randrange(256) for _ in range(16))
            sig = R.wots_sign(m, sk, pk_seed, a.copy())
            pk = R.wots_pkgen(sk, pk_seed, a.copy())
            assert pk == R.wots_pk_from_sig(sig, m, pk_seed, a.copy())
            if mode == R.MODE_PKGEN:
                m = bytes(16)                         # ignored by hardware
            frames += R.job_frame(mode, pk_seed, a, m, sk_seed=sk, sig=sig)
            exps += R.job_output(mode, sk, pk_seed, a, m, sig=sig)
        write_memh(f"sys_{name}_in.memh", words(frames, 4), 8)
        write_memh(f"sys_{name}_exp.memh", words(exps, 4), 8)
    return njobs


def main():
    njobs = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(SEED)
    ns = gen_shake(rng)
    nb = gen_base_w(rng)
    nl = gen_lane(rng)
    nj = gen_system(rng, njobs)
    with open(os.path.join(OUT, "vec_cfg.vh"), "w") as f:
        f.write(f"`define SHAKE_NCASES {ns}\n`define BW_NCASES {nb}\n"
                f"`define LANE_NCASES {nl}\n`define SYS_NJOBS {nj}\n")
    print(f"vectors: shake={ns} base_w={nb} lane={nl} system_jobs={nj} -> {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main()
