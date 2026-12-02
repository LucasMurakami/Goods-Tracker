"""Generates every app icon (Android, web, Windows) from one geometry.

Run from the app folder:  python tool/generate_app_icon.py
Needs only Pillow. Shapes are drawn at 4x and downsampled for anti-aliasing.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent

BRAND_RED = (217, 38, 28, 255)  # AppTheme.brandRed #D9261C
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)

# Geometry in a 1024 design space, glyph centred on (512, 512).
BG_RADIUS = 228
LID = (378, 262, 646, 330, 28)  # x0, y0, x1, y1, radius
BODY = (310, 354, 714, 786, 104)
CHECK = [(418, 574), (488, 644), (610, 502)]
GLYPH_SCALE = 1.1  # glyph zoom on the rounded-square icons
CHECK_WIDTH = 66
CHECK_WIDTH_SMALL = 92  # bolder check for 16-32 px so it survives downscaling


def _glyph(draw, s, scale, check_width, mono=False):
    """Draw jar + check. s = px per design unit, scale = glyph zoom around centre."""

    def p(x, y):
        return ((512 + (x - 512) * scale) * s, (512 + (y - 512) * scale) * s)

    for x0, y0, x1, y1, r in (LID, BODY):
        a, b = p(x0, y0), p(x1, y1)
        draw.rounded_rectangle([a, b], radius=r * scale * s, fill=WHITE)

    pts = [p(x, y) for x, y in CHECK]
    w = check_width * scale * s
    colour = CLEAR if mono else BRAND_RED
    draw.line(pts, fill=colour, width=round(w), joint="curve")
    for x, y in pts:  # round caps
        draw.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=colour)


def render(size, *, background="rounded", scale=GLYPH_SCALE, margin=0.0, mono=False):
    """background: 'rounded' (squircle on transparent), 'full' (bleed) or None."""
    ss = 4
    px = size * ss
    img = Image.new("RGBA", (px, px), CLEAR)
    draw = ImageDraw.Draw(img)
    s = px / 1024

    if background == "rounded":
        m = margin * px
        draw.rounded_rectangle([m, m, px - m, px - m], radius=BG_RADIUS * s * (1 - 2 * margin), fill=BRAND_RED)
    elif background == "full":
        draw.rectangle([0, 0, px, px], fill=BRAND_RED)

    glyph_scale = scale * (1 - 2 * margin)
    cw = CHECK_WIDTH_SMALL if size <= 32 else CHECK_WIDTH
    _glyph(draw, s, glyph_scale, cw, mono=mono)
    return img.resize((size, size), Image.LANCZOS)


def save(img, rel):
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("  ", rel)


def svg():
    r = lambda b: f'x="{b[0]}" y="{b[1]}" width="{b[2] - b[0]}" height="{b[3] - b[1]}" rx="{b[4]}"'
    pts = " ".join(f"{x},{y}" for x, y in CHECK)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" rx="{BG_RADIUS}" fill="#D9261C"/>
  <rect {r(LID)} fill="#FFFFFF"/>
  <rect {r(BODY)} fill="#FFFFFF"/>
  <polyline points="{pts}" fill="none" stroke="#D9261C" stroke-width="{CHECK_WIDTH}" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""


def main():
    (ROOT / "assets/icons/app_icon.svg").write_text(svg(), encoding="utf-8")
    print("   assets/icons/app_icon.svg")

    # In-app assets
    for n in (192, 512):
        save(render(n), f"assets/icons/icon_{n}.png")

    # Android: legacy (API < 26) + adaptive foreground / monochrome (108dp canvas, 66dp safe zone)
    for d, mult in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
        save(render(round(48 * mult), margin=0.04), f"android/app/src/main/res/mipmap-{d}/ic_launcher.png")
        fg = round(108 * mult)
        save(render(fg, background=None, scale=0.68), f"android/app/src/main/res/mipmap-{d}/ic_launcher_foreground.png")
        save(render(fg, background=None, scale=0.68, mono=True), f"android/app/src/main/res/mipmap-{d}/ic_launcher_monochrome.png")

    # Web
    save(render(32), "web/favicon.png")
    for n in (16, 32, 48):
        save(render(n), f"web/favicon-{n}.png")
    for n in (192, 512):
        save(render(n), f"web/icons/Icon-{n}.png")
        save(render(n, background="full", scale=0.88), f"web/icons/Icon-maskable-{n}.png")

    # Windows .ico with a hand-rendered image per size
    sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    imgs = [render(n) for n in sizes]
    ico = ROOT / "windows/runner/resources/app_icon.ico"
    imgs[-1].save(ico, format="ICO", sizes=[(n, n) for n in sizes], append_images=imgs[:-1])
    print("   windows/runner/resources/app_icon.ico")

    if len(sys.argv) > 1:  # optional preview sheet
        sheet = Image.new("RGBA", (1100, 560), (245, 245, 245, 255))
        sheet.alpha_composite(render(512), (20, 24))
        x = 560
        for n in (256, 128, 64, 48, 32, 16):
            sheet.alpha_composite(render(n), (x, 24))
            x += n + 16 if n < 256 else 0
            if n == 256:
                x, y0 = 560, 300
                break
        x = 560
        for n in (128, 64, 48, 32, 24, 16):
            sheet.alpha_composite(render(n), (x, 300))
            x += n + 18
        fg = Image.new("RGBA", (216, 216), BRAND_RED)
        fg.alpha_composite(render(216, background=None, scale=0.68))
        mask = Image.new("L", (216, 216), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, 215, 215], fill=255)
        circ = Image.new("RGBA", (216, 216), CLEAR)
        circ.paste(fg, (0, 0), mask)
        sheet.alpha_composite(circ, (840, 24))
        sheet.save(sys.argv[1])
        print("   preview ->", sys.argv[1])


if __name__ == "__main__":
    main()
