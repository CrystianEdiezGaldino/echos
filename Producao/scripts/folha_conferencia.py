"""Junta os quadros de conferência (<anim>_<i>.png + pose_frente.png) numa folha só.

Uso: python folha_conferencia.py <pasta_conferencia> <anim1> <anim2> ...
"""
import os
import sys

from PIL import Image, ImageDraw

CELL = 200
LABEL_W = 90


def main() -> None:
    folder, names = sys.argv[1], sys.argv[2:]
    sheet = Image.new("RGB", (LABEL_W + CELL * 5, CELL * len(names)), "white")
    draw = ImageDraw.Draw(sheet)
    for row, name in enumerate(names):
        draw.text((4, row * CELL + CELL // 2), name, fill="black")
        for i in range(4):
            path = os.path.join(folder, f"{name}_{i}.png")
            if os.path.exists(path):
                sheet.paste(Image.open(path).convert("RGB").resize((CELL, CELL)), (LABEL_W + i * CELL, row * CELL))
    front = os.path.join(folder, "pose_frente.png")
    sheet.paste(Image.open(front).convert("RGB").resize((CELL, CELL)), (LABEL_W + 4 * CELL, 0))
    sheet.save(os.path.join(folder, "folha_animacoes.png"))


main()
