import os
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg

ROOT = Path(__file__).resolve().parents[2]
V3_DIR = ROOT / "build" / "diver-review" / "v3frames"
V35_DIR = ROOT / "build" / "diver-review" / "v35frames"
CMP_DIR = ROOT / "build" / "diver-review" / "cmp35frames"
DOCS_DIR = ROOT / "docs" / "diver-25d-v3"
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()

def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    candidates = [
        "C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc",
        "C:/Windows/Fonts/simhei.ttf",
        "C:/Windows/Fonts/arial.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()

def compose_compare_frames() -> None:
    CMP_DIR.mkdir(parents=True, exist_ok=True)
    font_title = load_font(28, bold=True)
    font_sub = load_font(20, bold=False)

    # Pre-render static header/footer bar overlay to keep per-frame compositing fast
    header_h = 80
    mid_h = 580
    footer_h = 80
    w, h = 1600, header_h + mid_h + footer_h  # 1600 x 740
    base = Image.new("RGB", (w, h), (11, 23, 25))
    draw = ImageDraw.Draw(base)

    # Top labels matching compare.jpg visual language
    left_label = "V3   Godot 独立分层"
    right_label = "V3.5   动效 · 炉心光 · 蒸汽火星"
    lb = draw.textbbox((0, 0), left_label, font=font_title)
    rb = draw.textbbox((0, 0), right_label, font=font_title)
    draw.text((400 - (lb[2] - lb[0]) // 2, (header_h - (lb[3] - lb[1])) // 2 - 2), left_label, fill=(145, 199, 191), font=font_title)
    draw.text((1200 - (rb[2] - rb[0]) // 2, (header_h - (rb[3] - rb[1])) // 2 - 2), right_label, fill=(243, 200, 123), font=font_title)

    footer_label = "同一骨架   /   同步触发   /   部件延迟 · 炉心环境补光 · 排气管蒸汽火星"
    fb = draw.textbbox((0, 0), footer_label, font=font_sub)
    draw.text((800 - (fb[2] - fb[0]) // 2, header_h + mid_h + (footer_h - (fb[3] - fb[1])) // 2 - 2), footer_label, fill=(189, 208, 203), font=font_sub)

    for f in range(360):
        p3 = V3_DIR / f"{f:04d}.jpg"
        p35 = V35_DIR / f"{f:04d}.jpg"
        if not p3.exists() or not p35.exists():
            raise FileNotFoundError(f"Missing frame {f:04d}: {p3} or {p35}")
        im3 = Image.open(p3)
        im35 = Image.open(p35)
        if f < 288:
            box = (270, 30, 1430, 870)  # 1160 x 840 (aspect 1.381 -> 800 x 580)
        else:
            box = (180, 0, 1420, 900)   # 1240 x 900 (unarmed close-up centered)
        c3 = im3.crop(box).resize((799, mid_h), Image.Resampling.LANCZOS)
        c35 = im35.crop(box).resize((799, mid_h), Image.Resampling.LANCZOS)

        canvas = base.copy()
        canvas.paste(c3, (0, header_h))
        canvas.paste(c35, (801, header_h))
        # Crisp 2px center divider
        d = ImageDraw.Draw(canvas)
        d.rectangle([799, header_h, 800, header_h + mid_h - 1], fill=(34, 54, 58))
        out_path = CMP_DIR / f"{f:04d}.jpg"
        canvas.save(out_path, quality=94)
        if f == 70:
            canvas.save(DOCS_DIR / "compare-v3-v35.jpg", quality=94)
        if f % 60 == 0 or f == 359:
            print(f"composed compare frame {f + 1}/360", flush=True)

def encode_mp4(pattern: Path, out_mp4: Path) -> None:
    cmd = [
        FFMPEG,
        "-y",
        "-framerate", "30",
        "-i", str(pattern),
        "-c:v", "libx264",
        "-pix_fmt", "yuv420p",
        "-profile:v", "high",
        "-crf", "16",
        "-movflags", "+faststart",
        str(out_mp4),
    ]
    print("Running:", " ".join(cmd), flush=True)
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        print(res.stderr, file=sys.stderr)
        raise RuntimeError(f"ffmpeg failed with code {res.returncode}")

def main() -> None:
    print("Encoding diver-v35.mp4...", flush=True)
    encode_mp4(V35_DIR / "%04d.jpg", DOCS_DIR / "diver-v35.mp4")
    print("Composing V3 vs V3.5 comparison frames...", flush=True)
    compose_compare_frames()
    print("Encoding compare-v3-v35.mp4...", flush=True)
    encode_mp4(CMP_DIR / "%04d.jpg", DOCS_DIR / "compare-v3-v35.mp4")
    print("ALL DONE!", flush=True)

if __name__ == "__main__":
    main()
