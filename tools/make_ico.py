import struct
import os
import numpy as np
from PIL import Image

SRC = "tools/_icon_preview.png"
OUT = "app/windows/runner/resources/app_icon.ico"
SIZES = [16, 32, 48, 256]


def resize_preserve(img, size):
    img = img.copy()
    img.thumbnail((size, size), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    off = ((size - img.width) // 2, (size - img.height) // 2)
    canvas.paste(img, off, img)
    return canvas


def to_rgb(img):
    c = Image.new("RGBA", img.size, (255, 255, 255, 255))
    c.alpha_composite(img)
    return c.convert("RGB")


def make_bmp(img):
    """32-bit BGRA BMP + 1-bit AND mask, bottom-up (ICO format)."""
    w, h = img.size
    rgba = np.asarray(img.convert("RGBA"))
    rgb = rgba[:, :, :3][::-1]              # bottom-up RGB
    # 1-bit mask, padded to 4-byte rows, all opaque (1)
    mask_row_bytes = ((w + 31) // 32) * 4
    mask = np.ones((h, mask_row_bytes), dtype=np.uint8) * 0xFF
    header = struct.pack(
        "<IiiHHIIiiiI",
        40,          # bcSize
        w,           # width
        h * 2,       # height doubled (image + mask)
        1,           # planes
        32,          # bpp
        0,           # compression
        w * h * 4,   # image size
        0, 0, 0, 0,
    )
    raw = b"".join(row.tobytes() for row in rgb)
    mask_raw = b"".join(row.tobytes() for row in mask[::-1])
    return header + raw + mask_raw


def main():
    src = Image.open(SRC).convert("RGBA")
    frames = [to_rgb(resize_preserve(src, s)) for s in SIZES]

    entries = []
    data = b""
    for img in frames:
        w, h = img.size
        blob = make_bmp(img)
        offset = 6 + len(entries) * 16
        entries.append(struct.pack(
            "<BBBBHHII",
            w if w < 256 else 0,
            h if h < 256 else 0,
            0, 0, 1, 32, len(blob), offset,
        ))
        data += blob

    with open(OUT, "wb") as f:
        f.write(struct.pack("<HHH", 0, 1, len(entries)))
        for e in entries:
            f.write(e)
        f.write(data)
    print("wrote", OUT, round(os.path.getsize(OUT) / 1024, 1), "KB")
    print("frames:", ["%dx%d" % (e[0] or 256, e[1] or 256) for e in
                      [struct.unpack_from("<BBBBHHII", data, 6 + i * 16)
                       for i in range(len(entries))]])


if __name__ == "__main__":
    main()