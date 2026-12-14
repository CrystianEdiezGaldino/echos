"""Recorta as três vistas (frente, perfil, costas) de uma folha de turnaround, sem os rótulos.

Uso: python recortar_turnaround.py <imagem> <pasta_saida> <nome> [colunas_vazias_entre_vistas]
Saída: <nome>_frente.png, <nome>_perfil.png, <nome>_costas.png (1024 x 1024, mesma escala, fundo branco).
"""
import os
import sys

import numpy as np
from PIL import Image

INK_THRESHOLD = 45      # soma RGB abaixo do branco que conta como tinta
ROW_GAP = 12            # linhas vazias que separam o desenho do rótulo
COL_GAP = 25            # colunas vazias que separam uma vista da outra
MARGIN = 1.12
OUT_SIZE = 1024


def runs(flags, min_gap: int) -> list[tuple[int, int]]:
    out, start, last = [], None, None
    for i, flag in enumerate(flags):
        if not flag:
            continue
        if start is None:
            start = i
        elif i - last > min_gap:
            out.append((start, last))
            start = i
        last = i
    if start is not None:
        out.append((start, last))
    return out


def main() -> None:
    src, out_dir, name = sys.argv[1:4]
    col_gap = int(sys.argv[4]) if len(sys.argv) > 4 else COL_GAP
    im = Image.open(src).convert("RGB")
    mask = (765 - np.asarray(im).astype(int).sum(2)) > INK_THRESHOLD
    top, bottom = max(runs(mask.any(1), ROW_GAP), key=lambda r: r[1] - r[0])
    cols = runs(mask[top:bottom + 1].any(0), col_gap)
    cols = sorted(sorted(cols, key=lambda c: c[1] - c[0], reverse=True)[:3])
    if len(cols) != 3:
        sys.exit(f"{name}: esperava 3 vistas, achei {len(cols)}")
    boxes = []
    for x0, x1 in cols:
        ys = np.where(mask[top:bottom + 1, x0:x1 + 1].any(1))[0]
        boxes.append((x0, top + ys[0], x1 + 1, top + ys[-1] + 1))
    print(name, "arte", (top, bottom), "vistas", boxes)
    side = int(max(max(b[3] - b[1], b[2] - b[0]) for b in boxes) * MARGIN)
    top_all = min(b[1] for b in boxes)
    bot_all = max(b[3] for b in boxes)
    for label, b in zip(("frente", "perfil", "costas"), boxes):
        crop = im.crop((b[0], top_all, b[2], bot_all))
        canvas = Image.new("RGB", (side, side), (255, 255, 255))
        canvas.paste(crop, ((side - crop.width) // 2, (side - crop.height) // 2))
        canvas.resize((OUT_SIZE, OUT_SIZE), Image.LANCZOS).save(os.path.join(out_dir, f"{name}_{label}.png"))


main()
