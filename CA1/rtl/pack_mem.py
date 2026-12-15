#!/usr/bin/env python3
"""Pack the five source .mem files into sram_w.mem and sram_x.mem.

Run this script from the directory containing:
  fc1_weights.mem, fc1_bias.mem, fc2_weights.mem,
  fc2_bias.mem, test_image.mem

Each source item is a 16-bit hexadecimal FP16 word. Packed SRAM rows contain
seven lanes; lane 0 occupies the least-significant 16 bits, so each text line
is written in lane order 6, 5, ..., 0 (28 hex characters).
"""

from pathlib import Path
import re
import sys

ROOT = Path.cwd()


def read_words(filename: str, expected: int) -> list[int]:
    path = ROOT / filename
    if not path.is_file():
        raise FileNotFoundError(f"Missing {filename} in {ROOT}")

    words: list[int] = []
    for line_number, raw in enumerate(path.read_text(encoding="ascii").splitlines(), 1):
        line = raw.split("#", 1)[0].split("//", 1)[0].strip()
        if not line:
            continue
        for token in line.split():
            token = token.strip()
            if token.lower().startswith("0x"):
                token = token[2:]
            if not re.fullmatch(r"[0-9a-fA-F]{1,4}", token):
                raise ValueError(f"{filename}:{line_number}: invalid 16-bit hex word {token!r}")
            value = int(token, 16)
            if value > 0xFFFF:
                raise ValueError(f"{filename}:{line_number}: word exceeds 16 bits")
            words.append(value)

    if len(words) != expected:
        raise ValueError(f"{filename}: expected {expected} words, found {len(words)}")
    return words


def pack_row(lanes: list[int]) -> str:
    if len(lanes) != 7:
        raise ValueError("Every packed row must contain exactly seven lanes")
    # Lane 0 is bits [15:0], hence lane 0 is the rightmost hex word.
    return "".join(f"{word:04X}" for word in reversed(lanes))


def main() -> int:
    fc1_w = read_words("fc1_weights.mem", 6272)
    fc1_b = read_words("fc1_bias.mem", 8)
    fc2_w = read_words("fc2_weights.mem", 80)
    fc2_b = read_words("fc2_bias.mem", 10)
    image = read_words("test_image.mem", 784)

    w_rows: list[str] = []
    # Layer 1: 8 neurons x 112 rows, seven consecutive weights per row.
    for neuron in range(8):
        base = neuron * 784
        for block in range(112):
            start = base + block * 7
            w_rows.append(pack_row(fc1_w[start:start + 7]))

    # Bias rows 896..898: b1[0..7], b2[0..9], then three zeros.
    all_biases = fc1_b + fc2_b + [0, 0, 0]
    for row in range(3):
        w_rows.append(pack_row(all_biases[row * 7:row * 7 + 7]))

    # Layer 2: seven weights per even row; W2[d][7] and six zeros per odd row.
    for neuron in range(10):
        row_weights = fc2_w[neuron * 8:(neuron + 1) * 8]
        w_rows.append(pack_row(row_weights[:7]))
        w_rows.append(pack_row([row_weights[7], 0, 0, 0, 0, 0, 0]))

    x_rows: list[str] = []
    for row in range(112):
        x_rows.append(pack_row(image[row * 7:(row + 1) * 7]))

    if len(w_rows) != 919 or len(x_rows) != 112:
        raise AssertionError("Internal packing error: wrong row count")

    (ROOT / "sram_w.mem").write_text("\n".join(w_rows) + "\n", encoding="ascii")
    (ROOT / "sram_x.mem").write_text("\n".join(x_rows) + "\n", encoding="ascii")

    print("Created sram_w.mem: 919 rows, 28 hex characters per row")
    print("Created sram_x.mem: 112 rows, 28 hex characters per row")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (FileNotFoundError, ValueError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        print("No packed SRAM images were generated.", file=sys.stderr)
        raise SystemExit(1)
