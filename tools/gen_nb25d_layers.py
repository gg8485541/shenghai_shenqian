"""Nano Banana 3 registered 3-layer decomposition for 2.5D backgrounds & bosses.

Usage:
    python tools/gen_nb25d_layers.py [--targets bell furnace spire warden overseer matron priest] [--workers 4] [--force] [--contact-only]
"""
import argparse
import base64
import concurrent.futures
import io
import json
import os
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
INBOX = ROOT / "docs" / "nb25d-inbox"
BUILD = ROOT / "build"

API_URL = "https://generativelanguage.googleapis.com/v1beta/interactions"
API_REVISION = "2026-05-20"
MODEL = "gemini-nano-banana-3"

QUOTA_STOP = threading.Event()


def is_quota_error(code: int, body: str) -> bool:
    if code == 429:
        return True
    low = (body or "").lower()
    return any(
        k in low
        for k in ("resource_exhausted", "quota", "rate limit", "ratelimit", "billing", "limit exceeded")
    )

COMMON_RULES = (
    "Decompose this exact image into exactly 3 pixel-registered, full-canvas PNG layers "
    "ordered strictly from back to front (Layer 0 = farthest back, Layer 1 = middle, Layer 2 = closest foreground). "
    "CRITICAL RULES: "
    "1. Preserve the EXACT composition, pixel alignment, camera framing, silhouette, art style, linework, and color palette of the input image. "
    "2. DO NOT re-center, crop, zoom, rescale, rotate, or redesign any element. Every feature must sit at its exact original pixel coordinates so stacking Layer 0 + Layer 1 + Layer 2 reproduces the original image seamlessly. "
    "3. Cleanly inpaint occluded areas behind foreground objects so moderate 2.5D parallax camera movement never reveals empty holes. "
    "4. Output exactly 3 separate image layers and nothing else."
)

TARGETS = {
    "bell": {
        "kind": "bg",
        "src": "art/bell/workshop_bg.png",
        "crop": None,
        "pad_to": None,
        "aspect": "16:9",
        "out": [
            "art/bell/depth/far.png",
            "art/bell/depth/mid.png",
            "art/bell/depth/front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "Layer 0 (OPAQUE far backdrop, no transparency): vaulted stone ceiling, skylights with light shafts, distant swinging pendulums, far stone bridge, and distant misty gears/fog. Remove midground pillars/clock/chains and foreground rib arches/platform and cleanly inpaint behind them.\n"
            "Layer 1 (TRANSPARENT RGBA midground): mid-distance spine-like stone pillar, large right wall clockface and brass gears, hanging chains/hooks/cages, and mid archway masonry. Everything else must be fully transparent.\n"
            "Layer 2 (TRANSPARENT RGBA foreground): left and right foreground rib-bone archways with fleshy tendons, and the entire bottom stone/iron-grate combat floor platform with handrails. Everything else must be fully transparent."
        ),
    },
    "furnace": {
        "kind": "bg",
        "src": "art/furnace/foundry.png",
        "crop": None,
        "pad_to": None,
        "aspect": "16:9",
        "out": [
            "art/furnace/depth/far.png",
            "art/furnace/depth/mid.png",
            "art/furnace/depth/front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "Layer 0 (OPAQUE far backdrop, no transparency): distant red smokestacks, background foundry arches, industrial catwalks, red steam/haze, and side cylindrical tanks. Remove the central hanging cauldron/blood waterfalls and foreground flesh-wrapped arches/metal platform and cleanly inpaint behind them.\n"
            "Layer 1 (TRANSPARENT RGBA midground): central giant hanging brass-and-iron furnace cauldron with glowing furnace grate, four pouring red blood waterfalls, brass pipes, hanging chains, and glowing red blood pool surface. Everything else must be fully transparent.\n"
            "Layer 2 (TRANSPARENT RGBA foreground): left and right gothic arches wrapped in thick crimson muscle/flesh cables, and the entire bottom metal-and-pipe combat platform. Everything else must be fully transparent."
        ),
    },
    "spire": {
        "kind": "bg",
        "src": "art/spire/cathedral.png",
        "crop": None,
        "pad_to": None,
        "aspect": "16:9",
        "out": [
            "art/spire/depth/far.png",
            "art/spire/depth/mid.png",
            "art/spire/depth/front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "Layer 0 (OPAQUE far backdrop, no transparency): distant glowing cyan bioluminescent mushroom spires, deep gothic background shadows, and turquoise mist. Remove midground gothic arch tracery and foreground gnarled purple-mushroom pillars/stone platform and cleanly inpaint behind them.\n"
            "Layer 1 (TRANSPARENT RGBA midground): central ornate gothic stone/brass arch tracery, hanging luminous filament garlands/beads, and mid-depth slender mushroom stalks. Everything else must be fully transparent.\n"
            "Layer 2 (TRANSPARENT RGBA foreground): left and right massive gnarled root-pillars covered in large purple glowing mushrooms, and the entire bottom stone-slab and tangled-root combat platform. Everything else must be fully transparent."
        ),
    },
    "warden": {
        "kind": "boss",
        "src": "art/gate/parts.png",
        "crop": (784, 0, 784 + 752, 511),
        "pad_to": (766, 511),
        "aspect": "3:2",
        "out": [
            "art/gate/depth/warden_back.png",
            "art/gate/depth/warden_carapace.png",
            "art/gate/depth/warden_front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "All 3 layers MUST have clean transparent RGBA backgrounds (alpha = 0 outside the painted elements).\n"
            "Layer 0 (TRANSPARENT RGBA back): rear brass exhaust pipes, top handwheel valve, rear mechanical tubing, and the two farthest rear clawed legs.\n"
            "Layer 1 (TRANSPARENT RGBA middle): central domed mossy/riveted brass carapace body, inner gearwork, tangled red veins/tendrils, and side circular weapon mount sockets.\n"
            "Layer 2 (TRANSPARENT RGBA front): front fanged bone/skull faceplate and the two closest foreground clawed mechanical legs."
        ),
    },
    "overseer": {
        "kind": "boss",
        "src": "art/bell/overseer.png",
        "crop": (103, 30, 103 + 593, 30 + 706),
        "pad_to": (593, 741),
        "aspect": "4:5",
        "out": [
            "art/bell/depth/overseer_back.png",
            "art/bell/depth/overseer_torso.png",
            "art/bell/depth/overseer_front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "All 3 layers MUST have clean transparent RGBA backgrounds (alpha = 0 outside the painted elements).\n"
            "Layer 0 (TRANSPARENT RGBA back): towering gothic pointed iron arch frame behind the shoulders and all brass clockwork gears mounted on the back.\n"
            "Layer 1 (TRANSPARENT RGBA middle): central skeletal ribcage torso with glowing red core inside, spine/pelvis, and both articulated mechanical legs.\n"
            "Layer 2 (TRANSPARENT RGBA front): Roman-numeral clockface head with red eye, both large brass pauldrons/shoulder armor, and both articulated arms/hands."
        ),
    },
    "matron": {
        "kind": "boss",
        "src": "art/rigs/matron/body.png",
        "crop": None,
        "pad_to": (705, 1254),
        "aspect": "9:16",
        "out": [
            "art/furnace/depth/matron_back.png",
            "art/furnace/depth/matron_skirt.png",
            "art/furnace/depth/matron_front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "All 3 layers MUST have clean transparent RGBA backgrounds (alpha = 0 outside the painted elements).\n"
            "Layer 0 (TRANSPARENT RGBA back): ragged trailing dark-crimson back cape/tendrils hanging behind the silhouette and rear neck/back pipes.\n"
            "Layer 1 (TRANSPARENT RGBA middle): tall layered dark-red biomechanical flesh/filigree skirt, armored waist/pelvis, and torso chest area (keep chest core position exact).\n"
            "Layer 2 (TRANSPARENT RGBA front): tall brass organ-pipe crown, porcelain cracked mask head, spiked collar, and shoulder armor plates."
        ),
    },
    "priest": {
        "kind": "boss",
        "src": "art/spire/body.png",
        "crop": None,
        "pad_to": (1024, 1024),
        "aspect": "1:1",
        "out": [
            "art/spire/depth/priest_back.png",
            "art/spire/depth/priest_torso.png",
            "art/spire/depth/priest_front.png",
        ],
        "prompt": (
            COMMON_RULES + "\n"
            "All 3 layers MUST have clean transparent RGBA backgrounds (alpha = 0 outside the painted elements).\n"
            "Layer 0 (TRANSPARENT RGBA back): rear tangled roots, dark purple rear inner robe/cape behind the torso, and the far right-side hanging skeletal arm/claw.\n"
            "Layer 1 (TRANSPARENT RGBA middle): central exposed skeletal ribcage with glowing cyan mycelium, front ornate purple-and-gold brocade robes/skirt, and front ground roots.\n"
            "Layer 2 (TRANSPARENT RGBA front): blindfolded skull head, ornate bone-and-purple-mushroom shoulder pauldrons, and the foreground outstretched skeletal arm/claw on the left."
        ),
    },
}


def load_source(spec: dict) -> tuple[Image.Image, Image.Image, tuple[int, int, int, int]]:
    """Returns (orig_cropped, padded_input, unpad_box) where unpad_box crops padded_size -> orig_size."""
    img = Image.open(ROOT / spec["src"])
    if spec["crop"] is not None:
        img = img.crop(spec["crop"])
    mode = "RGBA" if spec["kind"] == "boss" else "RGB"
    orig = img.convert(mode)
    ow, oh = orig.size
    if spec["pad_to"] is None:
        return orig, orig, (0, 0, ow, oh)
    pw, ph = spec["pad_to"]
    dx = (pw - ow) // 2
    dy = (ph - oh) // 2
    padded = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    padded.paste(orig, (dx, dy))
    return orig, padded, (dx, dy, dx + ow, dy + oh)


def call_nb3(img: Image.Image, prompt: str, aspect: str, transparent_all: bool) -> list[Image.Image]:
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")

    resp_fmt = {
        "type": "image",
        "mime_type": "image/png",
        "aspect_ratio": aspect,
        "image_size": "2K",
    }
    if transparent_all:
        resp_fmt["background"] = "transparent"

    body = {
        "model": MODEL,
        "input": [
            {"type": "image", "mime_type": "image/png", "data": b64},
            {"type": "text", "text": prompt},
        ],
        "response_modalities": ["text", "image"],
        "generation_config": {"thinking_level": "high"},
        "response_format": resp_fmt,
    }
    req = urllib.request.Request(
        API_URL,
        data=json.dumps(body).encode("utf-8"),
        headers={
            "x-goog-api-key": os.environ["GEMINI_API_KEY"],
            "Content-Type": "application/json",
            "Api-Revision": API_REVISION,
        },
    )
    with urllib.request.urlopen(req, timeout=600) as resp:
        data = json.loads(resp.read())

    images: list[Image.Image] = []
    for step in data.get("steps", []):
        for c in step.get("content", []) or []:
            if c.get("type") == "image" and c.get("data"):
                raw = base64.b64decode(c["data"])
                images.append(Image.open(io.BytesIO(raw)))
    if not images and data.get("output_image", {}).get("data"):
        raw = base64.b64decode(data["output_image"]["data"])
        images.append(Image.open(io.BytesIO(raw)))
    return images


def clean_alpha(im: Image.Image) -> tuple[Image.Image, float]:
    rgba = np.array(im.convert("RGBA"), dtype=np.uint8)
    mask = rgba[:, :, 3] < 16
    rgba[mask] = 0
    mean_alpha = float(rgba[:, :, 3].mean()) / 255.0
    return Image.fromarray(rgba, "RGBA"), mean_alpha


def process_target(name: str, force: bool = False) -> tuple[str, bool, str]:
    spec = TARGETS[name]
    out_paths = [ROOT / p for p in spec["out"]]
    if not force and all(p.exists() for p in out_paths):
        return name, True, "skipped (already exists)"

    orig, padded, unpad_box = load_source(spec)
    pw, ph = padded.size
    transparent_all = spec["kind"] == "boss"

    last_err = ""
    for attempt in range(1, 3):
        if QUOTA_STOP.is_set():
            return name, False, "aborted: quota exhausted"
        prompt = spec["prompt"]
        if attempt == 2:
            prompt += (
                "\nRETRY NOTE: Previous attempt failed layer count or transparency validation. "
                "You MUST emit exactly 3 separate PNG images in back-to-front order, and every non-backdrop layer MUST have genuine alpha=0 transparency outside painted objects (never a solid white or colored background)."
            )
        try:
            t0 = time.time()
            raw_layers = call_nb3(padded, prompt, spec["aspect"], transparent_all)
            dt = time.time() - t0
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")[:500]
            last_err = f"HTTP {e.code}: {err_body}"
            print(f"[{name}] attempt {attempt} {last_err}", flush=True)
            if is_quota_error(e.code, err_body):
                QUOTA_STOP.set()
                print(f"[QUOTA STOP] [{name}] Quota/rate limit hit; stopping immediately without retry.", flush=True)
                return name, False, f"QUOTA_EXHAUSTED: {last_err}"
            continue
        except Exception as e:
            last_err = str(e)
            print(f"[{name}] attempt {attempt} error: {last_err}", flush=True)
            continue

        print(f"[{name}] attempt {attempt}: got {len(raw_layers)} image(s) in {dt:.1f}s: {[im.size for im in raw_layers]}", flush=True)
        if len(raw_layers) != 3:
            last_err = f"expected 3 layers, got {len(raw_layers)}"
            continue

        # Validate & post-process
        processed = []
        bad_alpha = False
        stats = []
        for idx, rim in enumerate(raw_layers):
            resized = rim.resize((pw, ph), Image.Resampling.LANCZOS)
            cropped = resized.crop(unpad_box)
            if spec["kind"] == "bg" and idx == 0:
                final_im = cropped.convert("RGB")
                stats.append("RGB")
            else:
                final_im, mean_a = clean_alpha(cropped)
                stats.append(f"RGBA(a={mean_a:.2f})")
                if mean_a > 0.97:
                    bad_alpha = True
                    last_err = f"layer {idx} appears opaque (mean_alpha={mean_a:.3f})"
            processed.append(final_im)

        if bad_alpha:
            print(f"[{name}] attempt {attempt} failed: {last_err} {stats}", flush=True)
            continue

        # Save to inbox and production art/*/depth/
        inbox_dir = INBOX / name
        inbox_dir.mkdir(parents=True, exist_ok=True)
        for idx, (raw_im, prod_im, out_p) in enumerate(zip(raw_layers, processed, out_paths)):
            raw_im.save(inbox_dir / f"{idx}.png")
            out_p.parent.mkdir(parents=True, exist_ok=True)
            prod_im.save(out_p)
        return name, True, f"ok in {dt:.1f}s {orig.size} {stats}"

    return name, False, last_err


def make_checker(w: int, h: int, cell: int = 16) -> Image.Image:
    yy, xx = np.indices((h, w))
    grid = ((xx // cell) + (yy // cell)) % 2
    arr = np.where(grid[:, :, None] == 0, 38, 56).astype(np.uint8)
    rgb = np.repeat(arr, 3, axis=2)
    return Image.fromarray(rgb, "RGB")


def build_contact_sheet(names: list[str], out_path: Path, cell_w: int = 360, cell_h: int = 240):
    cols = 5  # Original | L0 | L1 | L2 | Re-composited
    pad = 10
    header = 24
    W = cols * (cell_w + pad) + pad
    H = len(names) * (cell_h + header + pad) + pad
    sheet = Image.new("RGB", (W, H), (22, 24, 30))
    draw = ImageDraw.Draw(sheet)

    for r, name in enumerate(names):
        spec = TARGETS[name]
        orig, _, _ = load_source(spec)
        out_paths = [ROOT / p for p in spec["out"]]
        if not all(p.exists() for p in out_paths):
            continue
        layers = [Image.open(p) for p in out_paths]

        # Re-composite
        if spec["kind"] == "bg":
            comp = layers[0].convert("RGBA")
            comp = Image.alpha_composite(comp, layers[1].convert("RGBA"))
            comp = Image.alpha_composite(comp, layers[2].convert("RGBA"))
        else:
            comp = Image.new("RGBA", orig.size, (0, 0, 0, 0))
            for lay in layers:
                comp = Image.alpha_composite(comp, lay.convert("RGBA"))

        items = [
            (f"{name}: Original", orig),
            (f"{name}: L0", layers[0]),
            (f"{name}: L1", layers[1]),
            (f"{name}: L2", layers[2]),
            (f"{name}: Composite", comp),
        ]
        y0 = pad + r * (cell_h + header + pad)
        for c, (label, im) in enumerate(items):
            x0 = pad + c * (cell_w + pad)
            draw.text((x0 + 4, y0 + 4), label, fill=(225, 220, 200))
            bg = make_checker(cell_w, cell_h)
            scale = min(cell_w / im.width, cell_h / im.height)
            tw, th = max(1, int(im.width * scale)), max(1, int(im.height * scale))
            thumb = im.resize((tw, th), Image.Resampling.LANCZOS)
            ox = (cell_w - tw) // 2
            oy = (cell_h - th) // 2
            if thumb.mode == "RGBA":
                bg.paste(thumb, (ox, oy), thumb)
            else:
                bg.paste(thumb, (ox, oy))
            sheet.paste(bg, (x0, y0 + header))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"Saved contact sheet: {out_path} ({sheet.size})", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--targets", nargs="*", default=list(TARGETS.keys()))
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--contact-only", action="store_true")
    ap.add_argument(
        "--allow-paid-api",
        action="store_true",
        help="Explicitly allow direct GEMINI_API_KEY calls (only when user approves paid API usage).",
    )
    args = ap.parse_args()

    if not args.contact_only:
        if not args.allow_paid_api:
            print(
                "ERROR: Direct GEMINI_API_KEY calls are disabled by default (use Antigravity built-in image-generator free quota first). "
                "Pass --allow-paid-api ONLY when the user explicitly approves paid API usage.",
                file=sys.stderr,
            )
            sys.exit(2)
        if not os.environ.get("GEMINI_API_KEY"):
            print("ERROR: GEMINI_API_KEY not set", file=sys.stderr)
            sys.exit(1)
        results = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
            futs = {ex.submit(process_target, t, args.force): t for t in args.targets}
            for fut in concurrent.futures.as_completed(futs):
                name, ok, msg = fut.result()
                print(f"DONE [{name}] ok={ok} :: {msg}", flush=True)
                results.append((name, ok, msg))
                if QUOTA_STOP.is_set():
                    for pending in futs:
                        pending.cancel()
        if QUOTA_STOP.is_set():
            print("STOPPED: Quota exhausted; remaining tasks cancelled. Wait for user approval before continuing.", file=sys.stderr)
            sys.exit(3)
        failed = [r for r in results if not r[1]]
        if failed:
            print("FAILED TARGETS:", failed, file=sys.stderr)

    bgs = [t for t in ("bell", "furnace", "spire") if t in args.targets]
    bosses = [t for t in ("warden", "overseer", "matron", "priest") if t in args.targets]
    if bgs:
        build_contact_sheet(bgs, BUILD / "nb25d_check_bgs.png", cell_w=384, cell_h=216)
    if bosses:
        build_contact_sheet(bosses, BUILD / "nb25d_check_bosses.png", cell_w=320, cell_h=320)


if __name__ == "__main__":
    main()
