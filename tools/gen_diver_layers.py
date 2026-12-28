"""Nano Banana 3 pixel-registered layering for Classic Diver handoff (拆图交付单.md).

Usage:
    python tools/gen_diver_layers.py [--targets arm leg torso head] [--workers 4] [--force]
    python tools/gen_diver_layers.py --targets arm --arm-two-stage --force
    python tools/gen_diver_layers.py --previews-only
    python tools/gen_diver_layers.py --package-only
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
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
INBOX = ROOT / "docs" / "nb25d-inbox"
BUILD = ROOT / "build"
DELIVERY = BUILD / "diver-layer-delivery"
PREVIEW_DIR = DELIVERY / "preview"
OUT_ZIP = ROOT / "docs" / "diver-layer-delivery.zip"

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

COMMON_BASE = (
    "CRITICAL RULES: "
    "1. Preserve the EXACT composition, pixel alignment, scale, orientation, silhouette, hand-painted linework, wear/rust texture, lighting, and color palette of the input sprite. "
    "2. DO NOT re-center, crop, zoom, rescale, rotate, flip, or redesign any element. Every feature must remain at its exact original pixel coordinates so stacking the output layers at (0, 0) reproduces the original sprite seamlessly. "
    "3. ALL output layers MUST have genuine clean transparent RGBA backgrounds (alpha = 0 outside painted elements, natural anti-aliased edges, NO background fill, NO checkerboard, NO grid lines, NO labels, NO watermarks). "
    "4. Only inpaint the specific occluded joint/under-armor overlap regions described for each layer so articulated joint rotation never reveals gaps. Do NOT leave duplicate armor guards, rivets, or caps on underlying layers."
)

# Verified/reference pivots in local canvas coordinates (updated after visual check if needed)
PIVOTS = {
    "arm": {
        "shoulder": (102, 65),
        "elbow": (71, 230),
        "wrist": (94, 348),
    },
    "leg": {
        "hip": (66, 55),
        "knee": (63, 300),
        "ankle": (66, 437),
        "foot": (90, 538),
    },
    "head": {
        "neck": (160, 371),
    },
    "torso": {
        "waist": (171, 405),
    },
}

TARGETS = {
    "arm": {
        "src": "art/rig/base.png",
        "crop": (658, 512, 658 + 177, 512 + 497),  # 177 x 497
        "pad_to": (288, 512),  # exact 9:16
        "aspect": "9:16",
        "expected_layers": 4,
        "out": [
            "arm/hand.png",          # Layer 0 (back)
            "arm/upper_arm.png",     # Layer 1
            "arm/forearm.png",       # Layer 2
            "arm/shoulder_cap.png",  # Layer 3 (front)
        ],
        "prompt": (
            "Decompose this exact diving-suit arm sprite into EXACTLY 4 pixel-registered, full-canvas transparent RGBA PNG layers "
            "ordered strictly from back to front (Layer 0, Layer 1, Layer 2, Layer 3).\n"
            + COMMON_BASE + "\n"
            "Layer 0 (hand): ONLY the weathered brown leather/brass armored glove and fingers at the bottom. "
            "Cleanly inpaint a short rounded wrist connection stub (~18px tall) extending upward behind where the flared forearm wrist cuff sits, so rotating the wrist or hiding the hand for weapon swaps leaves no gap. Remove the entire sleeve, forearm cuff, and shoulder cap.\n"
            "Layer 1 (upper_arm): ONLY the weathered slate-blue diving cloth upper sleeve with its gold vertical seam piping and circular gold snowflake emblem. "
            "REMOVE the top curved golden-brass shoulder cap completely and cleanly inpaint matching weathered blue diving-suit cloth continuing smoothly upward into the shoulder dome underneath it. "
            "REMOVE the riveted blue-steel elbow cuff/ring and everything below it, and cleanly inpaint a rounded blue cloth elbow end extending slightly downward behind where the elbow ring sits.\n"
            "Layer 2 (forearm): ONLY the riveted blue-steel elbow ring/cuff, the weathered tan/cream forearm tube below it, and the flared weathered bronze/leather gauntlet wrist cuff. "
            "Keep the riveted elbow ring EXCLUSIVELY on this layer and cleanly complete a rounded rotatable elbow cap/back surface at the top of the elbow ring so bending the elbow 60 degrees never shows a flat cut. Remove the upper blue sleeve, shoulder cap, and glove fingers.\n"
            "Layer 3 (shoulder_cap): ONLY the curved golden-brass crescent shoulder armor cap at the very top of the arm, preserving its exact curved bottom overlap edge, dark trim, and rivets. Everything else must be completely transparent.\n"
            "Output EXACTLY 4 separate PNG images in order: Layer 0 (hand), Layer 1 (upper_arm), Layer 2 (forearm), Layer 3 (shoulder_cap)."
        ),
    },
    "leg": {
        "src": "art/rig/organs.png",
        "crop": (121, 449, 121 + 288, 449 + 559),  # 288 x 559
        "pad_to": (324, 576),  # exact 9:16
        "aspect": "9:16",
        "expected_layers": 3,
        "out": [
            "leg/thigh.png",  # Layer 0 (back)
            "leg/shin.png",   # Layer 1 (middle)
            "leg/boot.png",   # Layer 2 (front)
        ],
        "prompt": (
            "Decompose this exact hydraulic mechanical leg sprite into EXACTLY 3 pixel-registered, full-canvas transparent RGBA PNG layers "
            "ordered strictly from back to front (Layer 0, Layer 1, Layer 2).\n"
            + COMMON_BASE + "\n"
            "Layer 0 (thigh): ONLY the upper thigh assembly from the top circular brass hip socket ring down through the riveted upper hip armor, front silver hydraulic piston rod, and rear yellow/orange coil spring inside its curved brass frame. "
            "COMPLETELY REMOVE the ivory/bone riveted knee armor plate, the circular brass knee pivot pin, the lower shin, and the boot. "
            "Cleanly inpaint the lower hydraulic piston rod end and mechanical linkage rounding off behind where the knee armor plate sat, so bending the knee 45 degrees never reveals a gap or flat cut.\n"
            "Layer 1 (shin): ONLY the ivory/bone riveted knee armor guard, the circular brass knee pivot pin/axle, the lower mechanical brass shin strut, and the thin curved rear hose attached to the shin. "
            "Keep the knee armor guard and knee pivot pin EXCLUSIVELY on this layer. COMPLETELY REMOVE the upper thigh/coil spring above the knee, and COMPLETELY REMOVE the circular riveted brass ankle cover disc and entire boot below. "
            "Cleanly inpaint the lower brass shin strut continuing smoothly downward behind where the circular ankle cover disc sits.\n"
            "Layer 2 (boot): ONLY the circular riveted brass ankle cover disc and the entire weathered strapped leather-and-brass diving boot (keeping the boot straps, sole, heel, and toe completely intact at their exact original ground position). "
            "Keep the circular ankle cover disc EXCLUSIVELY on this layer. Everything above the ankle cover must be completely transparent.\n"
            "Output EXACTLY 3 separate PNG images in order: Layer 0 (thigh), Layer 1 (shin), Layer 2 (boot)."
        ),
    },
    "torso": {
        "src": "art/rig/base.png",
        "crop": (590, 19, 590 + 350, 19 + 445),  # 350 x 445
        "pad_to": (360, 450),  # exact 4:5
        "aspect": "4:5",
        "expected_layers": 1,
        "out": [
            "torso/suit_clean.png",
        ],
        "prompt": (
            "Edit this exact diving-suit torso sprite and output EXACTLY 1 pixel-registered, full-canvas transparent RGBA PNG image.\n"
            + COMMON_BASE + "\n"
            "Goal: Produce a clean torso without duplicate static shoulder armor so a separate articulated arm (which has its own brass shoulder cap and snowflake sleeve) will not double-outline against the torso.\n"
            "Specific edit: "
            "1. On the viewer's LEFT shoulder, cleanly REMOVE the domed golden-brass shoulder pauldron AND the protruding upper-arm sleeve stump with the circular snowflake emblem beneath it, replacing that shoulder socket edge with clean, natural weathered slate-blue diving-suit torso cloth curving neatly along the side of the corrugated brass harness hose. "
            "2. On the viewer's RIGHT shoulder, cleanly trim/remove the small protruding static brass shoulder cap peeking behind the right harness hose, leaving clean weathered blue diving-suit cloth at the shoulder socket edge. "
            "3. PRESERVE 100% unchanged at exact pixel coordinates: the brass neck collar, all blue diving-suit chest/waist fabric and seams, both corrugated brass shoulder harness hoses, the round chest pressure gauge, the diagonal leather cross-strap and buckle, the waist belt with brass buckle, hanging brass D-rings, and both weathered leather waist pouches.\n"
            "Output EXACTLY 1 transparent RGBA PNG image."
        ),
    },
    "head": {
        "src": "art/rig/base.png",
        "crop": (105, 3, 105 + 320, 3 + 459),  # 320 x 459
        "pad_to": (384, 480),  # exact 4:5
        "aspect": "4:5",
        "expected_layers": 3,
        "out": [
            "head/shell.png",     # Layer 0 (back)
            "head/side_cap.png",  # Layer 1 (middle)
            "head/visor.png",     # Layer 2 (front)
        ],
        "prompt": (
            "Decompose this exact vintage diving helmet sprite into EXACTLY 3 pixel-registered, full-canvas transparent RGBA PNG layers "
            "ordered strictly from back to front (Layer 0, Layer 1, Layer 2).\n"
            + COMMON_BASE + "\n"
            "Layer 0 (shell): The complete weathered cream-white and rusted metal diving helmet dome, including the top golden-brass trident ornament, all dome rivets/studs, the flared brass lower rim, AND the bottom corrugated breathing hose. "
            "COMPLETELY REMOVE the viewer's-left circular brass side cover/porthole AND COMPLETELY REMOVE the viewer's-right oval brass visor frame and teal glass. "
            "Cleanly inpaint continuous weathered cream/rusted metal helmet dome surface behind both removed parts so slight horizontal parallax shifting of the side cover and visor never exposes holes.\n"
            "Layer 1 (side_cap): ONLY the viewer's-left circular golden-brass side cover/porthole with its outer ring and mounting screws/bolts. Everything else must be completely transparent.\n"
            "Layer 2 (visor): ONLY the viewer's-right oval brass visor bezel/frame and its original weathered dark blue-green/teal glass lens. "
            "STRICTLY DO NOT add any eyeballs, pupils, glowing effects, or new reflections—preserve the exact original glass appearance. Everything else must be completely transparent.\n"
            "Output EXACTLY 3 separate PNG images in order: Layer 0 (shell), Layer 1 (side_cap), Layer 2 (visor)."
        ),
    },
}

ARM_STAGE_A_PROMPT = (
    "Decompose this exact diving-suit arm sprite into EXACTLY 3 pixel-registered, full-canvas transparent RGBA PNG layers "
    "ordered strictly from back to front (Layer 0, Layer 1, Layer 2).\n"
    + COMMON_BASE + "\n"
    "Layer 0 (hand): ONLY the weathered brown leather/brass armored glove and fingers at the bottom, with a short rounded wrist connection stub (~18px tall) inpainted upward behind the flared forearm wrist cuff.\n"
    "Layer 1 (upper_arm_with_cap): ONLY the top golden-brass shoulder cap AND the weathered slate-blue diving cloth upper sleeve with its gold seam and snowflake emblem. "
    "Remove the riveted elbow ring and everything below it, and cleanly inpaint a rounded blue cloth elbow end extending slightly behind where the elbow ring sits.\n"
    "Layer 2 (forearm): ONLY the riveted blue-steel elbow cuff/ring, weathered tan forearm tube, and flared bronze/leather gauntlet wrist cuff. "
    "Keep the riveted elbow ring exclusively on this layer and complete a rounded rotatable elbow cap at its top. Remove the upper blue sleeve, shoulder cap, and glove fingers.\n"
    "Output EXACTLY 3 separate PNG images in order: Layer 0 (hand), Layer 1 (upper_arm_with_cap), Layer 2 (forearm)."
)

ARM_STAGE_B_PROMPT = (
    "Decompose this exact upper-arm-with-shoulder-cap sprite into EXACTLY 2 pixel-registered, full-canvas transparent RGBA PNG layers "
    "ordered strictly from back to front (Layer 0, Layer 1).\n"
    + COMMON_BASE + "\n"
    "Layer 0 (upper_arm): ONLY the weathered slate-blue diving cloth upper sleeve with its gold vertical seam piping and circular gold snowflake emblem. "
    "COMPLETELY REMOVE the top curved golden-brass shoulder armor cap and cleanly inpaint matching weathered slate-blue diving cloth continuing smoothly upward into the rounded shoulder dome beneath it.\n"
    "Layer 1 (shoulder_cap): ONLY the curved golden-brass crescent shoulder armor cap at the top, preserving its exact curved bottom overlap edge, dark rim, and rivets. Everything else must be completely transparent.\n"
    "Output EXACTLY 2 separate PNG images in order: Layer 0 (upper_arm), Layer 1 (shoulder_cap)."
)


def load_source(spec: dict) -> tuple[Image.Image, Image.Image, tuple[int, int, int, int]]:
    img = Image.open(ROOT / spec["src"]).convert("RGBA")
    orig = img.crop(spec["crop"])
    ow, oh = orig.size
    pw, ph = spec["pad_to"]
    dx = (pw - ow) // 2
    dy = (ph - oh) // 2
    padded = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    padded.paste(orig, (dx, dy))
    return orig, padded, (dx, dy, dx + ow, dy + oh)


def call_nb3(img: Image.Image, prompt: str, aspect: str) -> list[Image.Image]:
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")

    body = {
        "model": MODEL,
        "input": [
            {"type": "image", "mime_type": "image/png", "data": b64},
            {"type": "text", "text": prompt},
        ],
        "response_modalities": ["text", "image"],
        "generation_config": {"thinking_level": "high"},
        "response_format": {
            "type": "image",
            "mime_type": "image/png",
            "aspect_ratio": aspect,
            "image_size": "2K",
            "background": "transparent",
        },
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


def unpad_and_clean(raw_im: Image.Image, pad_to: tuple[int, int], unpad_box: tuple[int, int, int, int]) -> tuple[Image.Image, float]:
    resized = raw_im.resize(pad_to, Image.Resampling.LANCZOS)
    cropped = resized.crop(unpad_box)
    return clean_alpha(cropped)


def run_call_with_retry(
    label: str,
    padded: Image.Image,
    prompt: str,
    aspect: str,
    expected_n: int,
    pad_to: tuple[int, int],
    unpad_box: tuple[int, int, int, int],
    max_attempts: int = 2,
) -> tuple[bool, list[Image.Image], list[Image.Image], str]:
    last_err = ""
    for attempt in range(1, max_attempts + 1):
        if QUOTA_STOP.is_set():
            return False, [], [], "aborted: quota exhausted"
        p = prompt
        if attempt > 1:
            p += (
                f"\nRETRY NOTE: Previous attempt failed ({last_err}). "
                f"You MUST output EXACTLY {expected_n} separate transparent RGBA PNG images in the exact requested order, "
                "with genuine alpha=0 transparency outside painted elements (never an opaque solid background or blank layer)."
            )
        try:
            t0 = time.time()
            raw_layers = call_nb3(padded, p, aspect)
            dt = time.time() - t0
        except urllib.error.HTTPError as e:
            err_body = e.read().decode("utf-8", errors="replace")[:500]
            last_err = f"HTTP {e.code}: {err_body}"
            print(f"[{label}] attempt {attempt} {last_err}", flush=True)
            if is_quota_error(e.code, err_body):
                QUOTA_STOP.set()
                print(f"[QUOTA STOP] [{label}] Quota/rate limit hit; stopping immediately without retry.", flush=True)
                return False, [], [], f"QUOTA_EXHAUSTED: {last_err}"
            continue
        except Exception as e:
            last_err = str(e)
            print(f"[{label}] attempt {attempt} error: {last_err}", flush=True)
            continue

        print(f"[{label}] attempt {attempt}: got {len(raw_layers)} image(s) in {dt:.1f}s: {[im.size for im in raw_layers]}", flush=True)
        if len(raw_layers) != expected_n:
            last_err = f"expected {expected_n} layers, got {len(raw_layers)}"
            continue

        processed = []
        stats = []
        bad = False
        for idx, rim in enumerate(raw_layers):
            final_im, mean_a = unpad_and_clean(rim, pad_to, unpad_box)
            stats.append(f"L{idx}:a={mean_a:.3f}")
            if mean_a > 0.97:
                bad = True
                last_err = f"layer {idx} appears opaque (mean_alpha={mean_a:.3f})"
            elif mean_a < 0.004:
                bad = True
                last_err = f"layer {idx} appears empty (mean_alpha={mean_a:.4f})"
            processed.append(final_im)

        if bad:
            print(f"[{label}] attempt {attempt} failed: {last_err} {stats}", flush=True)
            continue

        return True, raw_layers, processed, f"ok in {dt:.1f}s {stats}"
    return False, [], [], last_err


def process_arm_two_stage(spec: dict, orig: Image.Image, padded: Image.Image, unpad_box: tuple[int, int, int, int]) -> tuple[bool, list[Image.Image], list[Image.Image], str]:
    pw, ph = spec["pad_to"]
    ok_a, raw_a, proc_a, msg_a = run_call_with_retry(
        "arm:stageA", padded, ARM_STAGE_A_PROMPT, spec["aspect"], 3, (pw, ph), unpad_box, max_attempts=2
    )
    if not ok_a:
        return False, [], [], f"stageA failed: {msg_a}"

    # Re-pad Stage A Layer 1 (upper_arm_with_cap) back onto exact same padded canvas
    upper_with_cap_padded = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    upper_with_cap_padded.paste(proc_a[1], (unpad_box[0], unpad_box[1]))

    ok_b, raw_b, proc_b, msg_b = run_call_with_retry(
        "arm:stageB", upper_with_cap_padded, ARM_STAGE_B_PROMPT, spec["aspect"], 2, (pw, ph), unpad_box, max_attempts=2
    )
    if not ok_b:
        return False, [], [], f"stageB failed: {msg_b}"

    # Final order: hand (A0), upper_arm (B0), forearm (A2), shoulder_cap (B1)
    raw_layers = [raw_a[0], raw_b[0], raw_a[2], raw_b[1]]
    proc_layers = [proc_a[0], proc_b[0], proc_a[2], proc_b[1]]
    return True, raw_layers, proc_layers, f"two-stage ok ({msg_a} | {msg_b})"


def check_registration(name: str, orig: Image.Image, layers: list[Image.Image]) -> str:
    comp = Image.new("RGBA", orig.size, (0, 0, 0, 0))
    for lay in layers:
        comp = Image.alpha_composite(comp, lay)

    o_arr = np.array(orig, dtype=np.int16)
    c_arr = np.array(comp, dtype=np.int16)
    o_mask = o_arr[:, :, 3] > 32
    c_mask = c_arr[:, :, 3] > 32
    inter = np.logical_and(o_mask, c_mask).sum()
    union = np.logical_or(o_mask, c_mask).sum()
    iou = inter / max(1, union)
    if inter > 0:
        mae = float(np.abs(o_arr[o_mask & c_mask, :3] - c_arr[o_mask & c_mask, :3]).mean())
    else:
        mae = 255.0

    # Check small translation drift (-4..+4 px) on alpha silhouette
    oa = (o_arr[:, :, 3] > 32).astype(np.float32)
    ca = (c_arr[:, :, 3] > 32).astype(np.float32)
    best_dx, best_dy, best_score = 0, 0, -1.0
    h, w = oa.shape
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            y0_o, y1_o = max(0, dy), min(h, h + dy)
            x0_o, x1_o = max(0, dx), min(w, w + dx)
            y0_c, y1_c = max(0, -dy), min(h, h - dy)
            x0_c, x1_c = max(0, -dx), min(w, w - dx)
            sub_o = oa[y0_o:y1_o, x0_o:x1_o]
            sub_c = ca[y0_c:y1_c, x0_c:x1_c]
            inter_s = float((sub_o * sub_c).sum())
            union_s = float(((sub_o + sub_c) > 0).sum())
            sc = inter_s / max(1.0, union_s)
            if sc > best_score:
                best_score, best_dx, best_dy = sc, dx, dy

    # Check unexpected boundary alpha clipping
    edge_warn = []
    orig_edge = [
        int(o_arr[:, 0, 3].max()),
        int(o_arr[:, -1, 3].max()),
        int(o_arr[0, :, 3].max()),
        int(o_arr[-1, :, 3].max()),
    ]
    for i, lay in enumerate(layers):
        la = np.array(lay)[:, :, 3]
        le = [int(la[:, 0].max()), int(la[:, -1].max()), int(la[0, :].max()), int(la[-1, :].max())]
        if any(le[k] > 32 and orig_edge[k] <= 20 for k in range(4)):
            edge_warn.append(f"L{i}:edge={le}")

    warn_str = f" EDGE_CLIP={edge_warn}" if edge_warn else ""
    drift_str = f" drift=({best_dx:+d},{best_dy:+d})@IoU={best_score:.3f}" if (best_dx or best_dy) else " drift=(0,0)"
    return f"IoU={iou:.3f} MAE={mae:.1f}{drift_str}{warn_str}"


def process_target(name: str, force: bool = False, arm_two_stage: bool = False) -> tuple[str, bool, str]:
    spec = TARGETS[name]
    out_paths = [DELIVERY / p for p in spec["out"]]
    if not force and all(p.exists() for p in out_paths):
        orig, _, _ = load_source(spec)
        layers = [Image.open(p).convert("RGBA") for p in out_paths]
        diag = check_registration(name, orig, layers)
        return name, True, f"skipped (exists) | {diag}"

    orig, padded, unpad_box = load_source(spec)
    pw, ph = spec["pad_to"]

    if name == "arm" and arm_two_stage:
        ok, raw_layers, proc_layers, msg = process_arm_two_stage(spec, orig, padded, unpad_box)
    else:
        ok, raw_layers, proc_layers, msg = run_call_with_retry(
            name, padded, spec["prompt"], spec["aspect"], spec["expected_layers"], (pw, ph), unpad_box, max_attempts=2
        )
        if not ok and name == "arm" and not QUOTA_STOP.is_set():
            print("[arm] 4-layer single-pass failed; falling back to 2-stage pixel-registered split...", flush=True)
            ok, raw_layers, proc_layers, msg = process_arm_two_stage(spec, orig, padded, unpad_box)

    if not ok:
        return name, False, msg

    inbox_dir = INBOX / f"diver_{name}"
    inbox_dir.mkdir(parents=True, exist_ok=True)
    for idx, (raw_im, prod_im, out_p) in enumerate(zip(raw_layers, proc_layers, out_paths)):
        raw_im.save(inbox_dir / f"{idx}.png")
        out_p.parent.mkdir(parents=True, exist_ok=True)
        prod_im.save(out_p)

    diag = check_registration(name, orig, proc_layers)
    return name, True, f"{msg} | {diag}"


def make_checker(w: int, h: int, cell: int = 14) -> Image.Image:
    yy, xx = np.indices((h, w))
    grid = ((xx // cell) + (yy // cell)) % 2
    arr = np.where(grid[:, :, None] == 0, 38, 56).astype(np.uint8)
    rgb = np.repeat(arr, 3, axis=2)
    return Image.fromarray(rgb, "RGB")


def paste_fit(bg: Image.Image, im: Image.Image, pad: int = 8) -> Image.Image:
    canvas = bg.copy()
    cw, ch = canvas.size
    scale = min((cw - 2 * pad) / im.width, (ch - 2 * pad) / im.height)
    tw, th = max(1, int(round(im.width * scale))), max(1, int(round(im.height * scale)))
    thumb = im.resize((tw, th), Image.Resampling.LANCZOS)
    ox = (cw - tw) // 2
    oy = (ch - th) // 2
    canvas.paste(thumb, (ox, oy), thumb)
    return canvas


def build_pivot_guide():
    """Save build/diver_pivot_guide.png (NOT packaged in delivery ZIP) to verify joint centers visually."""
    names = ["arm", "leg", "head", "torso"]
    cell_w, cell_h = 340, 520
    pad, header = 12, 26
    W = len(names) * (cell_w + pad) + pad
    H = cell_h + header + 2 * pad
    sheet = Image.new("RGB", (W, H), (22, 24, 30))
    draw = ImageDraw.Draw(sheet)

    for idx, name in enumerate(names):
        spec = TARGETS[name]
        orig, _, _ = load_source(spec)
        vis = orig.copy()
        vd = ImageDraw.Draw(vis)
        for pname, (px, py) in PIVOTS[name].items():
            r = 7
            vd.ellipse((px - r, py - r, px + r, py + r), outline=(255, 70, 70, 255), width=2)
            vd.line((px - 14, py, px + 14, py), fill=(255, 230, 80, 255), width=1)
            vd.line((px, py - 14, px, py + 14), fill=(255, 230, 80, 255), width=1)
            vd.text((px + 9, py - 12), f"{pname}({px},{py})", fill=(255, 255, 160, 255))

        x0 = pad + idx * (cell_w + pad)
        draw.text((x0 + 4, pad + 4), f"{name} ({orig.width}x{orig.height})", fill=(230, 225, 205))
        tile = paste_fit(make_checker(cell_w, cell_h), vis, pad=6)
        sheet.paste(tile, (x0, pad + header))

    out_p = BUILD / "diver_pivot_guide.png"
    out_p.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_p)
    print(f"Saved pivot guide: {out_p} ({sheet.size})", flush=True)


def build_previews():
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    build_pivot_guide()

    # 1. original_vs_composite.png (2 columns per target stacked in 2x2 grid of pairs)
    pairs = []
    for name in ["arm", "leg", "head", "torso"]:
        spec = TARGETS[name]
        out_paths = [DELIVERY / p for p in spec["out"]]
        if not all(p.exists() for p in out_paths):
            continue
        orig, _, _ = load_source(spec)
        layers = [Image.open(p).convert("RGBA") for p in out_paths]
        comp = Image.new("RGBA", orig.size, (0, 0, 0, 0))
        for lay in layers:
            comp = Image.alpha_composite(comp, lay)
        label_r = "suit_clean" if name == "torso" else f"Composite ({len(layers)}L)"
        pairs.append((name, orig, comp, label_r))

    if pairs:
        cell_w, cell_h = 260, 380
        pad, header = 12, 26
        # 2 groups per row -> 4 columns
        cols = 4
        rows = (len(pairs) + 1) // 2
        W = cols * (cell_w + pad) + pad
        H = rows * (cell_h + header + pad) + pad
        sheet = Image.new("RGB", (W, H), (22, 24, 30))
        draw = ImageDraw.Draw(sheet)
        for i, (name, orig, comp, label_r) in enumerate(pairs):
            r = i // 2
            c_base = (i % 2) * 2
            y0 = pad + r * (cell_h + header + pad)
            for k, (lbl, im) in enumerate([(f"{name}: Original", orig), (f"{name}: {label_r}", comp)]):
                x0 = pad + (c_base + k) * (cell_w + pad)
                draw.text((x0 + 4, y0 + 4), lbl, fill=(230, 225, 205))
                tile = paste_fit(make_checker(cell_w, cell_h), im, pad=6)
                sheet.paste(tile, (x0, y0 + header))
        p_ovc = PREVIEW_DIR / "original_vs_composite.png"
        sheet.save(p_ovc)
        print(f"Saved preview: {p_ovc} ({sheet.size})", flush=True)

    # 2. layers_breakdown.png (one row per target: Original | L0 | L1 | ... | Composite)
    rows_data = []
    for name in ["arm", "leg", "head", "torso"]:
        spec = TARGETS[name]
        out_paths = [DELIVERY / p for p in spec["out"]]
        if not all(p.exists() for p in out_paths):
            continue
        orig, _, _ = load_source(spec)
        layers = [Image.open(p).convert("RGBA") for p in out_paths]
        comp = Image.new("RGBA", orig.size, (0, 0, 0, 0))
        for lay in layers:
            comp = Image.alpha_composite(comp, lay)
        items = [(f"{name}: orig", orig)]
        for p, lay in zip(spec["out"], layers):
            items.append((p, lay))
        if len(layers) > 1:
            items.append((f"{name}: comp", comp))
        rows_data.append(items)

    if rows_data:
        max_cols = max(len(r) for r in rows_data)
        cell_w, cell_h = 220, 320
        pad, header = 10, 24
        W = max_cols * (cell_w + pad) + pad
        H = len(rows_data) * (cell_h + header + pad) + pad
        sheet = Image.new("RGB", (W, H), (22, 24, 30))
        draw = ImageDraw.Draw(sheet)
        for r_idx, items in enumerate(rows_data):
            y0 = pad + r_idx * (cell_h + header + pad)
            for c_idx, (lbl, im) in enumerate(items):
                x0 = pad + c_idx * (cell_w + pad)
                draw.text((x0 + 4, y0 + 4), lbl, fill=(230, 225, 205))
                tile = paste_fit(make_checker(cell_w, cell_h), im, pad=6)
                sheet.paste(tile, (x0, y0 + header))
        p_brk = PREVIEW_DIR / "layers_breakdown.png"
        sheet.save(p_brk)
        print(f"Saved preview: {p_brk} ({sheet.size})", flush=True)

    # 3. bend_test.png: Arm elbow 60 deg, Leg knee 45 deg, Head +-8px yaw, Torso+Arm shoulder check
    panels: list[tuple[str, Image.Image]] = []

    # Arm 0 deg vs 60 deg elbow bend
    arm_paths = [DELIVERY / p for p in TARGETS["arm"]["out"]]
    if all(p.exists() for p in arm_paths):
        hand, upper_arm, forearm, shoulder_cap = [Image.open(p).convert("RGBA") for p in arm_paths]
        cw, ch = 460, 560
        ox, oy = 110, 35
        ex, ey = PIVOTS["arm"]["elbow"]
        elbow_c = (ox + ex, oy + ey)

        def render_arm(elbow_deg: float) -> Image.Image:
            canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            # Rotate hand and forearm around elbow_c (PIL positive = CCW = forward flex right/up)
            h_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            h_full.paste(hand, (ox, oy))
            h_rot = h_full.rotate(elbow_deg, resample=Image.Resampling.BICUBIC, center=elbow_c)

            f_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            f_full.paste(forearm, (ox, oy))
            f_rot = f_full.rotate(elbow_deg, resample=Image.Resampling.BICUBIC, center=elbow_c)

            u_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            u_full.paste(upper_arm, (ox, oy))

            s_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            s_full.paste(shoulder_cap, (ox, oy))

            # Stack back-to-front: hand -> upper_arm -> forearm -> shoulder_cap
            for lay in (h_rot, u_full, f_rot, s_full):
                canvas = Image.alpha_composite(canvas, lay)
            return canvas

        panels.append(("Arm 0 deg (Rest)", render_arm(0.0)))
        panels.append(("Arm Elbow Flex +60 deg", render_arm(60.0)))

    # Leg 0 deg vs 45 deg knee bend
    leg_paths = [DELIVERY / p for p in TARGETS["leg"]["out"]]
    if all(p.exists() for p in leg_paths):
        thigh, shin, boot = [Image.open(p).convert("RGBA") for p in leg_paths]
        cw, ch = 460, 620
        ox, oy = 140, 30
        kx, ky = PIVOTS["leg"]["knee"]
        knee_c = (ox + kx, oy + ky)

        def render_leg(knee_deg: float) -> Image.Image:
            canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            t_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            t_full.paste(thigh, (ox, oy))

            s_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            s_full.paste(shin, (ox, oy))
            s_rot = s_full.rotate(knee_deg, resample=Image.Resampling.BICUBIC, center=knee_c)

            b_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            b_full.paste(boot, (ox, oy))
            b_rot = b_full.rotate(knee_deg, resample=Image.Resampling.BICUBIC, center=knee_c)

            for lay in (t_full, s_rot, b_rot):
                canvas = Image.alpha_composite(canvas, lay)
            return canvas

        panels.append(("Leg 0 deg (Rest)", render_leg(0.0)))
        panels.append(("Leg Knee Flex -45 deg", render_leg(-45.0)))

    # Head slight yaw parallax (-8px / +8px)
    head_paths = [DELIVERY / p for p in TARGETS["head"]["out"]]
    if all(p.exists() for p in head_paths):
        shell, side_cap, visor = [Image.open(p).convert("RGBA") for p in head_paths]
        cw, ch = 360, 490
        ox, oy = 20, 15

        def render_head(dx: int) -> Image.Image:
            canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            s_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            s_full.paste(shell, (ox, oy))
            c_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            c_full.paste(side_cap, (ox + dx, oy))
            v_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            v_full.paste(visor, (ox + dx, oy))
            for lay in (s_full, c_full, v_full):
                canvas = Image.alpha_composite(canvas, lay)
            return canvas

        panels.append(("Head Yaw -8px", render_head(-8)))
        panels.append(("Head Yaw +8px", render_head(+8)))

    # Torso + Arm shoulder check (Original suit vs suit_clean + arm)
    torso_path = DELIVERY / TARGETS["torso"]["out"][0]
    if torso_path.exists() and all(p.exists() for p in arm_paths):
        orig_torso, _, _ = load_source(TARGETS["torso"])
        clean_torso = Image.open(torso_path).convert("RGBA")
        arm_comp = Image.new("RGBA", (177, 497), (0, 0, 0, 0))
        for p in arm_paths:
            arm_comp = Image.alpha_composite(arm_comp, Image.open(p).convert("RGBA"))
        # Scale arm slightly to match diver.gd ratio (.38 / .427 = 0.89) and align shoulder onto left socket
        sc = 0.89
        arm_s = arm_comp.resize((int(round(177 * sc)), int(round(497 * sc))), Image.Resampling.LANCZOS)
        # Rotate arm slightly forward (+20 deg) to expose any duplicate pauldron underneath
        cw, ch = 460, 560
        tx, ty = 80, 20
        sh_x, sh_y = tx + 68, ty + 125
        arm_canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        ax = sh_x - int(round(PIVOTS["arm"]["shoulder"][0] * sc))
        ay = sh_y - int(round(PIVOTS["arm"]["shoulder"][1] * sc))
        arm_canvas.paste(arm_s, (ax, ay))
        arm_rot = arm_canvas.rotate(22.0, resample=Image.Resampling.BICUBIC, center=(sh_x, sh_y))

        def stack_torso(torso_im: Image.Image) -> Image.Image:
            c = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            t_full = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            t_full.paste(torso_im, (tx, ty))
            c = Image.alpha_composite(c, t_full)
            c = Image.alpha_composite(c, arm_rot)
            return c

        panels.append(("Orig Torso + Arm (+22 deg)", stack_torso(orig_torso)))
        panels.append(("Clean Torso + Arm (+22 deg)", stack_torso(clean_torso)))

    if panels:
        cols = 4
        rows = (len(panels) + cols - 1) // cols
        cell_w, cell_h = 300, 380
        pad, header = 12, 26
        W = cols * (cell_w + pad) + pad
        H = rows * (cell_h + header + pad) + pad
        sheet = Image.new("RGB", (W, H), (22, 24, 30))
        draw = ImageDraw.Draw(sheet)
        for idx, (lbl, im) in enumerate(panels):
            r = idx // cols
            c = idx % cols
            x0 = pad + c * (cell_w + pad)
            y0 = pad + r * (cell_h + header + pad)
            draw.text((x0 + 4, y0 + 4), lbl, fill=(230, 225, 205))
            tile = paste_fit(make_checker(cell_w, cell_h), im, pad=6)
            sheet.paste(tile, (x0, y0 + header))
        p_bend = PREVIEW_DIR / "bend_test.png"
        sheet.save(p_bend)
        print(f"Saved preview: {p_bend} ({sheet.size})", flush=True)


def package_zip():
    OUT_ZIP.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(OUT_ZIP, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for p in sorted(DELIVERY.rglob("*")):
            if p.is_file() and p.name != ".gdignore":
                rel = p.relative_to(DELIVERY).as_posix()
                zf.write(p, arcname=rel)
    print(f"Packaged ZIP: {OUT_ZIP} ({OUT_ZIP.stat().st_size} bytes)", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--targets", nargs="*", default=["arm", "leg", "torso", "head"])
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--arm-two-stage", action="store_true")
    ap.add_argument("--previews-only", action="store_true")
    ap.add_argument("--package-only", action="store_true")
    ap.add_argument(
        "--allow-paid-api",
        action="store_true",
        help="Explicitly allow direct GEMINI_API_KEY calls (only when user approves paid API usage).",
    )
    args = ap.parse_args()

    if args.package_only:
        package_zip()
        return

    if not args.previews_only:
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
            futs = {
                ex.submit(process_target, t, args.force, args.arm_two_stage): t
                for t in args.targets
            }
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
            sys.exit(1)

    build_previews()


if __name__ == "__main__":
    main()
