"""Pack modular Diver pilot sprites & 2.5D Bell Workshop backdrop into zero-CORS assets_data.js."""
import base64
import io
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent.parent
OUT_DIR = Path(__file__).resolve().parent


def clean_base_alpha(im: Image.Image, thresh: int = 24) -> Image.Image:
    rgba = np.array(im.convert("RGBA"), dtype=np.uint8)
    rgba[rgba[:, :, 3] < thresh] = 0
    return Image.fromarray(rgba, "RGBA")


def encode_b64(im: Image.Image, max_size=None, as_jpeg: bool = False) -> str:
    work = im
    if max_size and (work.width > max_size[0] or work.height > max_size[1]):
        work = work.resize(max_size, Image.Resampling.LANCZOS)
    buf = io.BytesIO()
    if as_jpeg:
        work.convert("RGB").save(buf, format="JPEG", quality=86, optimize=True)
        mime = "image/jpeg"
    else:
        work.save(buf, format="PNG", optimize=True)
        mime = "image/png"
    return f"data:{mime};base64," + base64.b64encode(buf.getvalue()).decode("ascii")


def make_visor_eyes() -> tuple[Image.Image, dict]:
    """Render crisp 3-eye diving helmet visor patch matching diver.gd eye() positions."""
    # Patch covers local coordinates x in [-40, 80], y in [-110, 10] around neck (0, 0) at 2x scale (240x240)
    scale = 2
    ox, oy = 40, 110  # neck origin inside 120x120 logical patch
    im = Image.new("RGBA", (120 * scale, 120 * scale), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)

    eyes = [
        (36, -50, 14),
        (-9, -62, 7),
        (-3, -81, 5),
    ]
    for ex, ey, r in eyes:
        cx, cy = (ex + ox) * scale, (ey + oy) * scale
        rr = r * scale

        def circ(rad, col, off=(0, 0), outline=None, width=1):
            x0, y0 = cx + off[0] - rad, cy + off[1] - rad
            x1, y1 = cx + off[0] + rad, cy + off[1] + rad
            draw.ellipse((x0, y0, x1, y1), fill=col, outline=outline, width=width)

        # Brass socket matching diver.gd socket()
        circ(rr + 2 * scale, (41, 21, 26, 255))
        circ(rr, (204, 136, 63, 255))
        circ(max(2, rr - 2 * scale), (9, 38, 40, 255), outline=(255, 224, 161, 255), width=max(1, scale))
        # Cyan glowing iris + pupil + specular highlight
        circ(rr * 0.66, (25, 130, 124, 255), off=(rr * 0.08, 0))
        circ(rr * 0.52, (94, 196, 170, 255), off=(rr * 0.08, 0))
        circ(rr * 0.36, (4, 17, 23, 255), off=(rr * 0.10, 0))
        circ(max(2, rr * 0.16), (255, 255, 255, 245), off=(-rr * 0.16, -rr * 0.24))

    meta = {"w": 120, "h": 120, "px": ox, "py": oy}
    return im, meta


def main():
    base = clean_base_alpha(Image.open(ROOT / "art" / "rig" / "base.png"), 24)
    organs = Image.open(ROOT / "art" / "rig" / "organs.png").convert("RGBA")
    parts_sheet = Image.open(ROOT / "art" / "gate" / "parts.png").convert("RGBA")

    # Exact rects & pivots from diver.gd PIECES
    crops = {
        "helmet": (base, (105, 3, 320, 459), (265, 374)),
        "suit": (base, (590, 19, 350, 445), (761, 424)),
        "scarf": (base, (1018, 92, 509, 376), (1485, 188)),
        "sleeve": (base, (658, 512, 177, 497), (760, 577)),
        "chest_furnace": (organs, (55, 23, 424, 408), (268, 236)),
        "back_thruster": (organs, (1092, 16, 385, 426), (1306, 283)),
        "leg_boot": (organs, (121, 449, 288, 559), (211, 987)),
        "arm_drill": (parts_sheet, (0, 600, 766, 302), (707, 752)),
        "arm_shield": (parts_sheet, (898, 515, 510, 494), (1153, 757)),
    }

    images = {}
    meta = {}
    for key, (sheet, (x, y, w, h), (piv_x, piv_y)) in crops.items():
        sub = sheet.crop((x, y, x + w, y + h))
        images[key] = encode_b64(sub)
        meta[key] = {"w": w, "h": h, "px": piv_x - x, "py": piv_y - y}

    visor_im, visor_meta = make_visor_eyes()
    images["visor_eyes"] = encode_b64(visor_im)
    meta["visor_eyes"] = visor_meta

    # 3-layer 2.5D Bell Workshop backdrop
    bg_far = Image.open(ROOT / "art" / "bell" / "depth" / "far.png").convert("RGB")
    bg_mid = Image.open(ROOT / "art" / "bell" / "depth" / "mid.png").convert("RGBA")
    bg_front = Image.open(ROOT / "art" / "bell" / "depth" / "front.png").convert("RGBA")
    images["bg_far"] = encode_b64(bg_far, (1280, 720), as_jpeg=True)
    images["bg_mid"] = encode_b64(bg_mid, (1280, 720), as_jpeg=False)
    images["bg_front"] = encode_b64(bg_front, (1280, 720), as_jpeg=False)

    payload = {"images": images, "meta": meta}
    js_path = OUT_DIR / "assets_data.js"
    js_path.write_text("window.DIVER_ASSETS = " + json.dumps(payload) + ";\n", encoding="utf-8")
    print(f"Wrote {js_path} ({js_path.stat().st_size / (1024 * 1024):.2f} MB)")


if __name__ == "__main__":
    main()
