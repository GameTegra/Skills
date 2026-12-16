#!/usr/bin/env python3
"""Önizleme sayfası: görselleri koyu, nötr bir zeminde yan yana tek resimde birleştirir (Pillow gerekir).

    python3 sheet.py [--height 128] [--per-row 8] <çıktı.png> <görsel> ...

Doku ve model önizlemelerini seçerken ya da ekran görüntülerini karşılaştırırken kullan
(rakip incelemesinde --per-row 4: her satır bir oyun).
"""
import argparse

from PIL import Image

GAP = 6


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--height", type=int, default=128, help="her görselin yüksekliği (piksel)")
    ap.add_argument("--per-row", type=int, default=8, help="satır başına görsel")
    ap.add_argument("out")
    ap.add_argument("images", nargs="+")
    a = ap.parse_args()
    ims = [Image.open(p).convert("RGBA") for p in a.images]
    ims = [im.resize((max(1, im.width * a.height // im.height), a.height), Image.LANCZOS) for im in ims]
    rows = [ims[i:i + a.per_row] for i in range(0, len(ims), a.per_row)]
    width = max(sum(im.width + GAP for im in row) for row in rows)
    sheet = Image.new("RGBA", (width, (a.height + GAP) * len(rows)), (48, 48, 52, 255))
    for j, row in enumerate(rows):
        x = 0
        for im in row:
            sheet.alpha_composite(im, (x, j * (a.height + GAP)))
            x += im.width + GAP
    sheet.convert("RGB").save(a.out)


if __name__ == "__main__":
    main()
