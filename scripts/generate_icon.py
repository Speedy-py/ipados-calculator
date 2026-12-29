"""Generates the 1024x1024 App Icon matching the Apple Calculator aesthetic."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SCALE = 2
SIZE = 1024 * SCALE

BG = (0, 0, 0, 255)
DARK = (51, 51, 51, 255)
LIGHT = (165, 165, 165, 255)
ORANGE = (255, 149, 0, 255)
WHITE = (255, 255, 255, 255)

image = Image.new("RGBA", (SIZE, SIZE), BG)
draw = ImageDraw.Draw(image)


def font(size: int):
    for candidate in (
        r"C:\Windows\Fonts\segoeui.ttf",
        r"C:\Windows\Fonts\arial.ttf",
        "/System/Library/Fonts/SFNS.ttf",
        "/Library/Fonts/Arial.ttf",
    ):
        if Path(candidate).exists():
            return ImageFont.truetype(candidate, size * SCALE)
    return ImageFont.load_default()


def centered_text(box, text, fill, size):
    x0, y0, x1, y1 = box
    f = font(size)
    bbox = draw.textbbox((0, 0), text, font=f)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.text(
        (x0 + (x1 - x0 - tw) / 2 - bbox[0], y0 + (y1 - y0 - th) / 2 - bbox[1]),
        text,
        font=f,
        fill=fill,
    )


diameter = 132 * SCALE
h_gap = 32 * SCALE
v_gap = 24 * SCALE
total_w = 4 * diameter + 3 * h_gap
total_h = 5 * diameter + 4 * v_gap
left = (SIZE - total_w) / 2
top = (SIZE - total_h) / 2

rows = [
    [("⌫", LIGHT), ("AC", LIGHT), ("%", LIGHT), ("÷", ORANGE)],
    [("7", DARK), ("8", DARK), ("9", DARK), ("×", ORANGE)],
    [("4", DARK), ("5", DARK), ("6", DARK), ("−", ORANGE)],
    [("1", DARK), ("2", DARK), ("3", DARK), ("+", ORANGE)],
    [("+/−", DARK), ("0", DARK), (".", DARK), ("=", ORANGE)],
]

def draw_backspace(box):
    x0, y0, x1, y1 = box
    pad = diameter * 0.20
    bx0, by0 = x0 + pad, y0 + pad * 1.25
    bx1, by1 = x1 - pad, y1 - pad * 1.25
    stroke = 5 * SCALE
    draw.rounded_rectangle((bx0, by0, bx1, by1), radius=10 * SCALE, outline=WHITE, width=stroke)
    cx = bx0 + (bx1 - bx0) * 0.44
    cy = (by0 + by1) / 2
    r = 9 * SCALE
    draw.line((cx - r, cy - r, cx + r, cy + r), fill=WHITE, width=stroke)
    draw.line((cx + r, cy - r, cx - r, cy + r), fill=WHITE, width=stroke)


for r, row in enumerate(rows):
    for c, (label, color) in enumerate(row):
        x0 = left + c * (diameter + h_gap)
        y0 = top + r * (diameter + v_gap)
        box = (x0, y0, x0 + diameter, y0 + diameter)
        draw.ellipse(box, fill=color)
        if label == "⌫":
            draw_backspace(box)
        else:
            text_size = 44 if len(label) <= 2 else (34 if label == "+/−" else 32)
            centered_text(box, label, WHITE, text_size)

out = Path(__file__).resolve().parent.parent / "CalculatorApp" / "CalculatorApp" / "Assets.xcassets" / "AppIcon.appiconset" / "icon-1024.png"
image.resize((1024, 1024), Image.Resampling.LANCZOS).save(out, "PNG", optimize=True)
print(f"Wrote {out}")
