import numpy as np
from PIL import Image, ImageFilter
from collections import deque

SRC = "GoodsTracker-Icon.jpg"


def fit_bg_gradient(rgb, degree=2):
    """Fit a smooth polynomial surface to the image border pixels.
    Returns a (h, w, 3) float array approximating the background."""
    h, w = rgb.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w]
    # Collect border samples
    border_idx = (
        (ys == 0) | (ys == h - 1) | (xs == 0) | (xs == w - 1)
    )
    bx = xs[border_idx].astype(float) / w
    by = ys[border_idx].astype(float) / h
    bval = rgb[border_idx].astype(float)
    # Build design matrix for a degree-2 polynomial in normalized coords
    cols = [np.ones_like(bx), bx, by, bx * bx, by * by, bx * by]
    A = np.stack(cols, axis=1)
    # Least-squares fit per channel
    coef, *_ = np.linalg.lstsq(A, bval, rcond=None)
    xn = xs.astype(float) / w
    yn = ys.astype(float) / h
    D = np.stack(
        [np.ones_like(xn), xn, yn, xn * xn, yn * yn, xn * yn], axis=2
    )
    bg = (D @ coef).clip(0, 255)
    return bg


def flood_fill_alpha(rgb, tol=34, feather=6):
    h, w = rgb.shape[:2]
    bg = fit_bg_gradient(rgb)
    dist = np.abs(rgb.astype(float) - bg).sum(axis=2)
    is_bg = dist <= tol
    visited = np.zeros((h, w), bool)
    q = deque()
    for x in range(0, w, 3):
        for y in (0, h - 1):
            if is_bg[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((y, x))
    for y in range(0, h, 3):
        for x in (0, w - 1):
            if is_bg[y, x] and not visited[y, x]:
                visited[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_bg[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))
    alpha = np.where(visited, 0, 255).astype(np.uint8)
    if feather > 0:
        aimg = Image.fromarray(alpha, "L").filter(ImageFilter.GaussianBlur(feather))
        alpha = np.asarray(aimg)
        alpha = np.where(alpha > 200, 255, alpha).astype(np.uint8)
    return np.dstack([rgb, alpha])


def resize_preserve(rgba, size, pad=(255, 255, 255, 0)):
    img = Image.fromarray(rgba, "RGBA")
    img.thumbnail((size, size), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), pad)
    off = ((size - img.width) // 2, (size - img.height) // 2)
    canvas.paste(img, off, img)
    return canvas


def main():
    rgb = np.asarray(Image.open(SRC).convert("RGB"))
    print("source", rgb.shape)
    rgba = flood_fill_alpha(rgb, tol=34, feather=6)
    total = rgba.shape[0] * rgba.shape[1]
    print("removed px:", int((rgba[:, :, 3] == 0).sum()), "of", total)
    Image.fromarray(rgba, "RGBA").save("tools/_icon_preview.png")
    print("preview -> tools/_icon_preview.png")


if __name__ == "__main__":
    main()