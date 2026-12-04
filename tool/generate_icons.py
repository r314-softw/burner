#!/usr/bin/env python3
"""Generate Peteca's app icons, in-app mark and splash images.

The artwork is the shuttlecock icon in assets/branding/icon-source.png (the
designed squircle). The shuttlecock itself is cut out of it by colour, so
every platform gets the same drawing: launcher icons, adaptive foregrounds,
the transparent in-app mark, the tray icon and the white notification
silhouette.

Usage (from the repo root):
    python3 tool/generate_icons.py
Requires Pillow.
"""

import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "assets", "branding", "icon-source.png")

# Keep in sync with BurnerTheme (lib/ui/theme.dart),
# android/app/src/main/res/values/colors.xml, web/index.html and
# linux/runner/my_application.cc.
OLIVE_TOP = (0x45, 0x3A, 0x0C)  # BurnerTheme.brandOlive
OLIVE_BOTTOM = (0x7A, 0x64, 0x18)  # BurnerTheme.brandOliveLight
GOLD = (0xFF, 0xCC, 0x00)  # BurnerTheme.brandGold


def shuttle(source):
    """The shuttlecock on transparent, tightly cropped to its ink.

    Background pixels are olive (red > green, max channel <= ~0x80). Ink is
    gold/lime/coral (bright) or teal (green well above red). Soft edges come
    from how bright a pixel is between the two, and take the outline's gold
    so no olive fringe is left.
    """
    src = source.convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    sp, op = src.load(), out.load()
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = sp[x, y]
            if a == 0:
                continue
            if g > r + 30:  # teal feather
                op[x, y] = (r, g, b, a)
                continue
            m = max(r, g, b)
            t = (m - 128) / (196 - 128)
            if t >= 1:
                op[x, y] = (r, g, b, a)
            elif t > 0:
                op[x, y] = GOLD + (round(a * t),)
    return out.crop(out.getbbox())


def fit(mark, size, scale):
    """`mark` centred on a transparent `size` square, `scale` of its side."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    side = round(size * scale)
    w, h = mark.size
    f = side / max(w, h)
    m = mark.resize((max(1, round(w * f)), max(1, round(h * f))), Image.LANCZOS)
    canvas.alpha_composite(m, ((size - m.width) // 2, (size - m.height) // 2))
    return canvas


def olive(size):
    """The icon's olive diagonal gradient, full bleed."""
    img = Image.new("RGBA", (size, size))
    draw = ImageDraw.Draw(img)
    for i in range(2 * size):
        t = i / max(1, 2 * size - 1)
        c = tuple(round(a + (b - a) * t) for a, b in zip(OLIVE_TOP, OLIVE_BOTTOM))
        draw.line([(i, 0), (0, i)], fill=c + (255,), width=2)
    return img


def rounded_icon(source, size):
    """The designed squircle (launcher, favicon, desktop)."""
    return source.resize((size, size), Image.LANCZOS)


def full_bleed_icon(mark, size, scale=0.6):
    """Olive square to the edges with the mark in the safe zone (maskable)."""
    img = olive(size)
    img.alpha_composite(fit(mark, size, scale))
    return img


def notification_icon(mark, size, scale=0.9):
    """Android status-bar icon: the shuttlecock as a white silhouette.

    Android only uses the alpha channel, so the holes between the feathers
    are what keeps it readable.
    """
    alpha = fit(mark, size * 4, scale).getchannel("A").resize((size, size), Image.LANCZOS)
    icon = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    icon.putalpha(alpha)
    return icon


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT))


def main():
    source = Image.open(SOURCE).convert("RGBA")
    mark = shuttle(source)

    # Reusable artwork (store listings, README) and the in-app mark, which
    # PetecaMark loads as a Flutter asset (2x/3x for sharp rendering).
    save(rounded_icon(source, 1024), "assets", "branding", "icon.png")
    save(fit(mark, 1024, 1.0), "assets", "branding", "mark.png")
    save(fit(mark, 128, 1.0), "assets", "branding", "mark_small.png")

    # Web: favicon, PWA icons, splash image.
    save(rounded_icon(source, 64), "web", "favicon.png")
    for size in (192, 512):
        save(rounded_icon(source, size), "web", "icons", f"Icon-{size}.png")
        save(full_bleed_icon(mark, size), "web", "icons", f"Icon-maskable-{size}.png")
    save(fit(mark, 256, 0.92), "web", "splash", "flame.png")

    # Android: legacy launcher icons (48dp), adaptive foregrounds (108dp, art
    # inside the 66dp safe zone), pre-Android-12 splash (96dp) and the
    # notification icon (24dp).
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    res = ("android", "app", "src", "main", "res")
    for name, factor in densities.items():
        save(rounded_icon(source, round(48 * factor)), *res, f"mipmap-{name}", "ic_launcher.png")
        save(fit(mark, round(108 * factor), 0.5),
             *res, f"drawable-{name}", "ic_launcher_foreground.png")
        save(fit(mark, round(96 * factor), 0.9), *res, f"drawable-{name}", "splash.png")
        save(notification_icon(mark, round(24 * factor)),
             *res, f"drawable-{name}", "ic_stat_peteca.png")

    # Windows: app/installer icon (multi-size .ico).
    ico = rounded_icon(source, 256)
    path = os.path.join(ROOT, "windows", "runner", "resources", "app_icon.ico")
    ico.save(path, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("wrote", os.path.relpath(path, ROOT))

    # Linux: window/desktop icon, and the top-bar (AppIndicator) icon, which
    # tray_manager loads from data/flutter_assets.
    save(rounded_icon(source, 512), "linux", "icons", "burner.png")
    save(fit(mark, 64, 0.94), "assets", "tray", "burner_tray.png")


if __name__ == "__main__":
    main()
