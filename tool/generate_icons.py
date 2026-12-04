#!/usr/bin/env python3
"""Generate Peteca's app icons, in-app mark and splash images.

The artwork is the shuttlecock outline in assets/branding/source/:
icon-dark.png (mist outline on an ink squircle) is the launcher and desktop
icon; mark-white.png (the outline alone, on transparent) gives everything
else: adaptive foregrounds, the in-app mark (tinted by Flutter), splash
images, the tray icon and the notification silhouette. The light and round
variants are kept there for store listings and docs.

Usage (from the repo root):
    python3 tool/generate_icons.py
Requires Pillow.
"""

import base64
import io
import os
import re

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = os.path.join(ROOT, "assets", "branding", "source")

# Keep in sync with BurnerTheme (lib/ui/theme.dart),
# android/app/src/main/res/values/colors.xml, web/index.html and
# linux/runner/my_application.cc.
INK = (0x00, 0x0C, 0x12)  # BurnerTheme.brandInk
MIST = (0xDF, 0xF4, 0xFF)  # BurnerTheme.brandMist


def load(name):
    return Image.open(os.path.join(SOURCES, name)).convert("RGBA")


def mark_in(colour, source):
    """The outline in one colour on transparent, cropped to its ink."""
    alpha = source.getchannel("A")
    out = Image.new("RGBA", source.size, colour + (0,))
    out.putalpha(alpha)
    return out.crop(alpha.getbbox())


def fit(mark, size, scale):
    """`mark` centred on a transparent `size` square, `scale` of its side."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    side = round(size * scale)
    w, h = mark.size
    f = side / max(w, h)
    m = mark.resize((max(1, round(w * f)), max(1, round(h * f))), Image.LANCZOS)
    canvas.alpha_composite(m, ((size - m.width) // 2, (size - m.height) // 2))
    return canvas


def resized(source, size):
    return source.resize((size, size), Image.LANCZOS)


def full_bleed_icon(mark, size, scale=0.6):
    """Ink square to the edges with the mark in the safe zone (maskable)."""
    img = Image.new("RGBA", (size, size), INK + (255,))
    img.alpha_composite(fit(mark, size, scale))
    return img


def notification_icon(mark, size, scale=0.92):
    """Android status-bar icon: the outline in white (only alpha is used)."""
    alpha = fit(mark, size * 4, scale).getchannel("A").resize((size, size), Image.LANCZOS)
    icon = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    icon.putalpha(alpha)
    return icon


def inline_web_splash(mark):
    """Writes the mark into web/index.html's splash (`--mark`) as a data URI,
    so it shows with the page instead of popping in."""
    buf = io.BytesIO()
    mark.save(buf, "PNG", optimize=True)
    uri = "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()
    path = os.path.join(ROOT, "web", "index.html")
    with open(path, encoding="utf-8") as f:
        html = f.read()
    html, n = re.subn(r'--mark: url\("data:image/png;base64,[^"]*"\)', f'--mark: url("{uri}")', html)
    if n != 1:
        raise SystemExit("web/index.html: no --mark data URI to replace")
    with open(path, "w", encoding="utf-8") as f:
        f.write(html)
    print("wrote web/index.html (splash mark)")


def save(img, *parts):
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print("wrote", os.path.relpath(path, ROOT))


def main():
    icon = load("icon-dark.png")
    mark = mark_in(MIST, load("mark-white.png"))

    # Reusable artwork (store listings, README) and the in-app mark, which
    # PetecaMark loads as a Flutter asset and tints (2x/3x for sharpness).
    save(resized(icon, 1024), "assets", "branding", "icon.png")
    save(resized(load("icon-light.png"), 1024), "assets", "branding", "icon-light.png")
    save(fit(mark, 1024, 1.0), "assets", "branding", "mark.png")
    save(fit(mark, 192, 1.0), "assets", "branding", "mark_small.png")

    # Web: favicon, PWA icons, splash image.
    save(resized(icon, 64), "web", "favicon.png")
    for size in (192, 512):
        save(resized(icon, size), "web", "icons", f"Icon-{size}.png")
        save(full_bleed_icon(mark, size), "web", "icons", f"Icon-maskable-{size}.png")
    inline_web_splash(fit(mark, 192, 1.0))

    # Android: legacy launcher icons (48dp), adaptive foregrounds (108dp, art
    # inside the 66dp safe zone, on the ink background from colors.xml),
    # pre-Android-12 splash (96dp) and the notification icon (24dp).
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    res = ("android", "app", "src", "main", "res")
    for name, factor in densities.items():
        save(resized(icon, round(48 * factor)), *res, f"mipmap-{name}", "ic_launcher.png")
        save(fit(mark, round(108 * factor), 0.56),
             *res, f"drawable-{name}", "ic_launcher_foreground.png")
        save(fit(mark, round(96 * factor), 0.9), *res, f"drawable-{name}", "splash.png")
        save(notification_icon(mark, round(24 * factor)),
             *res, f"drawable-{name}", "ic_stat_peteca.png")

    # Windows: app/installer icon (multi-size .ico).
    path = os.path.join(ROOT, "windows", "runner", "resources", "app_icon.ico")
    resized(icon, 256).save(
        path, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("wrote", os.path.relpath(path, ROOT))

    # Linux: window/desktop icon, and the top-bar (AppIndicator) icon, which
    # tray_manager loads from data/flutter_assets. Ubuntu's top bar is dark,
    # so the tray gets the light outline.
    save(resized(icon, 512), "linux", "icons", "burner.png")
    save(fit(mark, 64, 0.94), "assets", "tray", "burner_tray.png")


if __name__ == "__main__":
    main()
