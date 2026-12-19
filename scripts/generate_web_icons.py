"""Generate square PWA icons from assets/images/logo_methodist_light.png."""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC_LOGO = ROOT / "assets" / "images" / "logo_methodist_light.png"
WEB_DIR = ROOT / "web"
ICONS_DIR = WEB_DIR / "icons"
BG_COLOR = (0xFA, 0xF9, 0xF7, 255)  # #FAF9F7


def render_square_icon(logo: Image.Image, size: int, scale: float, opaque: bool = True) -> Image.Image:
    """Center logo proportionally inside a square #FAF9F7 canvas."""
    mode = "RGB" if opaque else "RGBA"
    bg = BG_COLOR[:3] if opaque else BG_COLOR
    canvas = Image.new(mode, (size, size), bg)

    max_dim = max(1, int(round(size * scale)))
    src_w, src_h = logo.size
    ratio = min(max_dim / src_w, max_dim / src_h)
    target_w = max(1, int(round(src_w * ratio)))
    target_h = max(1, int(round(src_h * ratio)))

    resized = logo.resize((target_w, target_h), Image.Resampling.LANCZOS)
    offset_x = (size - target_w) // 2
    offset_y = (size - target_h) // 2
    canvas.paste(resized, (offset_x, offset_y), resized)
    return canvas


def main() -> None:
    ICONS_DIR.mkdir(parents=True, exist_ok=True)
    with Image.open(SRC_LOGO) as im:
        logo = im.convert("RGBA")

        outputs = [
            (ICONS_DIR / "Icon-192.png", 192, 0.78, True),
            (ICONS_DIR / "Icon-512.png", 512, 0.78, True),
            (ICONS_DIR / "Icon-maskable-192.png", 192, 0.66, True),
            (ICONS_DIR / "Icon-maskable-512.png", 512, 0.66, True),
            (ICONS_DIR / "apple-touch-icon.png", 180, 0.78, True),
            (WEB_DIR / "favicon.png", 32, 0.84, True),
        ]

        for path, size, scale, opaque in outputs:
            icon = render_square_icon(logo, size, scale, opaque=opaque)
            icon.save(path, format="PNG", optimize=True)
            print(f"Generated {path.relative_to(ROOT)} ({icon.size[0]}x{icon.size[1]})")


if __name__ == "__main__":
    main()
