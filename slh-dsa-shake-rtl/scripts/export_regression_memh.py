"""Export the bare-metal WOTS vector tables as 32-bit RTL memories."""
import argparse
from pathlib import Path
import re

from gen_regression_vectors import MODES


def read_tables(path):
    source = path.read_text()
    count = int(re.search(r"CASES_PER_MODE\s*=\s*(\d+)", source)[1])
    tables = {}
    for mode, input_words, output_words in MODES:
        for suffix, width in (("in", input_words), ("exp", output_words)):
            name = f"{mode}_{suffix}"
            table = re.search(
                rf"\b{name}\[CASES_PER_MODE\]\[{width}\][^=]*=\s*\{{(.*?)\}};",
                source, re.DOTALL,
            )
            if table is None:
                raise ValueError(f"{path}: missing {name} table")
            rows = re.findall(r"\{([^{}]*)\}", table[1])
            words = [re.findall(r"0x([0-9a-fA-F]{8})u\b", row) for row in rows]
            if len(rows) != count or any(len(row) != width for row in words):
                raise ValueError(f"{path}: expected {count} rows of {width} words for {name}")
            tables[name] = [int(word, 16) for row in words for word in row]
    return count, tables


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("kv260_header", type=Path)
    parser.add_argument("de2_header", type=Path)
    parser.add_argument("output_dir", type=Path)
    args = parser.parse_args()

    count, tables = read_tables(args.kv260_header)
    if (count, tables) != read_tables(args.de2_header):
        raise ValueError("KV260 and DE2 firmware vectors differ")

    args.output_dir.mkdir(parents=True, exist_ok=True)
    for name, words in tables.items():
        (args.output_dir / f"sys_{name}.memh").write_text(
            "".join(f"{word:08x}\n" for word in words)
        )
    (args.output_dir / "firmware_vec_cfg.vh").write_text(f"`define FW_NJOBS {count}\n")
    print(f"Exported {count} firmware vectors per mode for both RTL wrappers")


if __name__ == "__main__":
    main()
