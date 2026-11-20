#!/usr/bin/env python3
"""Generate antialiased, nine-slice PNGs for the Fcitx5 Classic UI theme."""

from pathlib import Path

from PIL import Image, ImageDraw

THEME_DIR = Path(__file__).resolve().parent
PANEL_COLOR = "#11161F"
BORDER_COLOR = "#047078"
SELECTED_COLOR = "#24595C"
SCALE = 4


def rounded_image(filename, size, radius, fill, border=None):
    image = Image.new("RGBA", (size * SCALE, size * SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(
        (0, 0, size * SCALE - 1, size * SCALE - 1),
        radius=radius * SCALE,
        fill=fill,
        outline=border,
        width=SCALE if border else 1,
    )
    image.resize((size, size), Image.Resampling.LANCZOS).save(THEME_DIR / filename)


rounded_image("panel.png", 32, 14, PANEL_COLOR, BORDER_COLOR)
rounded_image("selected.png", 24, 11, SELECTED_COLOR)
