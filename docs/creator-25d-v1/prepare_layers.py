"""
Prepare, alpha-matte, pixel-register, and pack Nano Banana 3 layered assets
for the Half-Awakened Creator 2.5D stereo prototype.
"""
import base64
import io
import json
import os
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(r"n:\sjgame\圣骸深潜")
ARTIFACT_DIR = Path(r"C:\Users\Administrator\.gemini\antigravity\brain\7c49fc46-c8a5-4759-81c1-83b8f2ceee1b")
OUT_DIR = ROOT / "docs" / "creator-25d-v1"
RAW_DIR = OUT_DIR / "raw"
LAYERS_DIR = OUT_DIR / "layers"

RAW_DIR.mkdir(parents=True, exist_ok=True)
LAYERS_DIR.mkdir(parents=True, exist_ok=True)


def find_latest(prefix: str) -> Path | None:
    matches = sorted(ARTIFACT_DIR.glob(f"{prefix}*"), key=lambda p: p.stat().st_mtime, reverse=True)
    # Prefer v2 if present
    v2 = [m for m in matches if "_v2_" in m.name]
    if v2:
        return v2[0]
    return matches[0] if matches else None


def remove_white_bg_smart(
    img: Image.Image,
    ref_alpha: np.ndarray | None = None,
    border_thresh: int = 236,
    interior_thresh: int = 247,
    min_interior_area: int = 30,
) -> Image.Image:
    """
    Remove solid white background using border flood-fill + safe pure-white cavity removal,
    preserving white porcelain surfaces enclosed by dark ink outlines, then defringe edges.
    """
    rgba = np.array(img.convert("RGBA"), dtype=np.float32)
    h, w, _ = rgba.shape
    r, g, b, a = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2], rgba[:, :, 3]

    # Check if image already has substantial transparency
    if (a < 20).mean() > 0.15:
        out = rgba.copy()
        out[a < 16] = 0
        return Image.fromarray(out.astype(np.uint8), "RGBA")

    min_c = np.minimum(np.minimum(r, g), b)
    max_c = np.maximum(np.maximum(r, g), b)
    chroma = max_c - min_c

    # Candidate background pixels for flood fill from border
    is_bg_cand = (min_c >= border_thresh) & (chroma <= 22)
    bg_mask = np.zeros((h, w), dtype=bool)
    q = deque()

    for x in range(w):
        if is_bg_cand[0, x]:
            bg_mask[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x]:
            bg_mask[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not bg_mask[y, 0]:
            bg_mask[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not bg_mask[y, w - 1]:
            bg_mask[y, w - 1] = True
            q.append((y, w - 1))

    # Also seed from pixels that are strictly transparent in original creator.png AND near-white here
    if ref_alpha is not None and ref_alpha.shape == (h, w):
        ref_bg_seed = (ref_alpha < 10) & (min_c >= 242) & (chroma <= 14)
        ys, xs = np.where(ref_bg_seed & (~bg_mask))
        for y, x in zip(ys, xs):
            bg_mask[y, x] = True
            q.append((int(y), int(x)))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not bg_mask[ny, nx] and is_bg_cand[ny, nx]:
                bg_mask[ny, nx] = True
                q.append((ny, nx))

    # Also detect enclosed pure-white cavities (like gaps between veins or arches)
    pure_white = (min_c >= interior_thresh) & (chroma <= 10) & (~bg_mask)
    visited = np.zeros((h, w), dtype=bool)
    ys, xs = np.where(pure_white)
    for sy, sx in zip(ys, xs):
        if visited[sy, sx]:
            continue
        comp = []
        cq = deque([(int(sy), int(sx))])
        visited[sy, sx] = True
        while cq:
            cy, cx = cq.popleft()
            comp.append((cy, cx))
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and pure_white[ny, nx]:
                    visited[ny, nx] = True
                    cq.append((ny, nx))
        if len(comp) >= min_interior_area:
            for cy, cx in comp:
                bg_mask[cy, cx] = True

    # Soft alpha matte along 2px fringe bordering bg_mask
    # Dilate bg_mask by 1 and 2 pixels
    def dilate1(m: np.ndarray) -> np.ndarray:
        out = m.copy()
        out[1:, :] |= m[:-1, :]
        out[:-1, :] |= m[1:, :]
        out[:, 1:] |= m[:, :-1]
        out[:, :-1] |= m[:, 1:]
        return out

    ring1 = dilate1(bg_mask) & (~bg_mask)
    ring2 = dilate1(ring1 | bg_mask) & (~bg_mask) & (~ring1)

    alpha = np.where(bg_mask, 0.0, 255.0)
    # Estimate partial coverage on ring1 & ring2 for white-matted anti-aliased edges
    for ring, strength in ((ring1, 1.0), (ring2, 0.45)):
        # Brightness closeness to pure white
        lum = 0.299 * r + 0.587 * g + 0.114 * b
        # Pixels that are very light & low chroma on the immediate border are anti-aliased white blend
        whiteness = np.clip((lum - 160.0) / 95.0, 0.0, 1.0) * np.clip(1.0 - chroma / 45.0, 0.0, 1.0)
        cov = np.clip(1.0 - whiteness * strength, 0.0, 1.0)
        # Un-premultiply RGB against white background
        safe_cov = np.maximum(cov, 0.08)
        for ch_idx in range(3):
            ch = rgba[:, :, ch_idx]
            unpre = np.clip((ch - (1.0 - cov) * 255.0) / safe_cov, 0.0, 255.0)
            rgba[:, :, ch_idx] = np.where(ring & (whiteness > 0.12), unpre, ch)
        alpha = np.where(ring & (whiteness > 0.12), cov * 255.0, alpha)

    alpha[alpha < 14] = 0.0
    rgba[:, :, 3] = alpha
    rgba[alpha == 0, :3] = 0.0
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def align_layer_to_ref(layer: Image.Image, ref_rgba: np.ndarray, max_shift: int = 18) -> tuple[Image.Image, tuple[int, int]]:
    """
    Find optimal small (dx, dy) integer shift aligning `layer` to `ref_rgba`
    using downsampled edge-magnitude normalized correlation.
    """
    w, h = layer.size
    scale = 4
    sw, sh = w // scale, h // scale

    lay_arr = np.array(layer.resize((sw, sh), Image.Resampling.BILINEAR), dtype=np.float32)
    ref_small = np.array(
        Image.fromarray(ref_rgba.astype(np.uint8), "RGBA").resize((sw, sh), Image.Resampling.BILINEAR),
        dtype=np.float32,
    )

    def edge_mag(arr: np.ndarray) -> np.ndarray:
        lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) * (arr[:, :, 3] / 255.0)
        gx = np.abs(np.diff(lum, axis=1, prepend=lum[:, :1]))
        gy = np.abs(np.diff(lum, axis=0, prepend=lum[:1, :]))
        return gx + gy

    e_lay = edge_mag(lay_arr)
    e_ref = edge_mag(ref_small)
    mask_lay = lay_arr[:, :, 3] > 64

    if mask_lay.sum() < 50:
        return layer, (0, 0)

    best_score = -1e9
    best_dx, best_dy = 0, 0
    s_range = max(1, max_shift // scale)

    for dy in range(-s_range, s_range + 1):
        for dx in range(-s_range, s_range + 1):
            # Shift e_lay by (dx, dy)
            y0_s = max(0, dy)
            y1_s = min(sh, sh + dy)
            x0_s = max(0, dx)
            x1_s = min(sw, sw + dx)
            y0_l = max(0, -dy)
            y1_l = y0_l + (y1_s - y0_s)
            x0_l = max(0, -dx)
            x1_l = x0_l + (x1_s - x0_s)

            a_patch = e_lay[y0_l:y1_l, x0_l:x1_l]
            b_patch = e_ref[y0_s:y1_s, x0_s:x1_s]
            score = float((a_patch * b_patch).sum()) - 0.02 * (dx * dx + dy * dy) * float(a_patch.mean() + 1.0)
            if score > best_score:
                best_score = score
                best_dx, best_dy = dx * scale, dy * scale

    if best_dx == 0 and best_dy == 0:
        return layer, (0, 0)

    shifted = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shifted.paste(layer, (best_dx, best_dy))
    return shifted, (best_dx, best_dy)


def encode_png_b64(img: Image.Image, max_size: tuple[int, int] | None = None, as_jpeg: bool = False) -> str:
    work = img
    if max_size and (img.size[0] > max_size[0] or img.size[1] > max_size[1]):
        work = img.resize(max_size, Image.Resampling.LANCZOS)
    buf = io.BytesIO()
    if as_jpeg:
        work.convert("RGB").save(buf, format="JPEG", quality=88, optimize=True)
        mime = "image/jpeg"
    else:
        work.save(buf, format="PNG", optimize=True)
        mime = "image/png"
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    return f"data:{mime};base64,{b64}"


def main():
    creator_orig = Image.open(ROOT / "art" / "chamber" / "creator.png").convert("RGBA")
    cw, ch = creator_orig.size  # 1024 x 1536
    creator_np = np.array(creator_orig, dtype=np.float32)
    creator_alpha = creator_np[:, :, 3]

    ventricle_orig = Image.open(ROOT / "art" / "chamber" / "ventricle.png").convert("RGBA")
    ventricle_1600 = ventricle_orig.resize((1600, 900), Image.Resampling.LANCZOS)

    regalia_orig = Image.open(ROOT / "art" / "chamber" / "regalia.png").convert("RGBA")
    angel_orig = Image.open(ROOT / "art" / "chamber" / "angel.png").convert("RGBA")

    # 1. Process 5 Boss layers
    boss_specs = [
        ("layer_0_back_hoses", "raw_back_hoses"),
        ("layer_1_veins", "raw_veins"),
        ("layer_2_skirt", "raw_skirt"),
        ("layer_3_torso_arm", "raw_torso_arm"),
        ("layer_4_head_crown", "raw_head_crown"),
    ]
    boss_layers: dict[str, Image.Image] = {}

    for out_name, prefix in boss_specs:
        src = find_latest(prefix)
        if not src:
            raise FileNotFoundError(f"Missing raw layer for {prefix}")
        raw_img = Image.open(src).convert("RGBA")
        # Copy raw to docs/creator-25d-v1/raw/
        raw_img.save(RAW_DIR / f"{prefix}.png")
        resized = raw_img.resize((cw, ch), Image.Resampling.LANCZOS)
        # Note: for back_hoses, veins, head_crown, skirt, we have inpainted bleed outside original visible mask,
        # so pass ref_alpha only for torso_arm/skirt where interior cavities match creator.png alpha.
        ref_a = creator_alpha if out_name in ("layer_3_torso_arm", "layer_2_skirt") else None
        matted = remove_white_bg_smart(resized, ref_alpha=ref_a)
        aligned, shift = align_layer_to_ref(matted, creator_np, max_shift=20)
        aligned.save(LAYERS_DIR / f"{out_name}.png")
        boss_layers[out_name] = aligned
        print(f"[Boss] {out_name}: src={src.name}, shift={shift}")

    # Save rest composite check (left: original creator.png, right: stacked 5 layers on dark bg)
    comp = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    for name in ("layer_0_back_hoses", "layer_1_veins", "layer_2_skirt", "layer_3_torso_arm", "layer_4_head_crown"):
        comp = Image.alpha_composite(comp, boss_layers[name])

    check = Image.new("RGB", (cw * 2, ch), (10, 22, 30))
    check.paste(creator_orig, (0, 0), creator_orig)
    check.paste(comp, (cw, 0), comp)
    check.resize((1024, 768), Image.Resampling.LANCZOS).save(LAYERS_DIR / "rest_composite_check.png")
    print("Saved rest_composite_check.png")

    # 2. Process 3 Backdrop layers
    bg_far_src = find_latest("raw_bg_far")
    bg_mid_src = find_latest("raw_bg_mid_heart")
    bg_front_src = find_latest("raw_bg_front_pillars")

    if not bg_far_src or not bg_front_src:
        raise FileNotFoundError("Missing bg_far or bg_front_pillars")

    bg_far = Image.open(bg_far_src).convert("RGB").resize((1600, 900), Image.Resampling.LANCZOS)
    bg_far.save(RAW_DIR / "raw_bg_far.png")
    bg_far.save(LAYERS_DIR / "bg_0_far.png")

    bg_front_raw = Image.open(bg_front_src).convert("RGBA")
    bg_front_raw.save(RAW_DIR / "raw_bg_front_pillars.png")
    bg_front_resized = bg_front_raw.resize((1600, 900), Image.Resampling.LANCZOS)
    bg_front = remove_white_bg_smart(bg_front_resized, border_thresh=238, interior_thresh=246, min_interior_area=20)
    # Restore far-right 2.8% outer framing column from original ventricle if cleared
    bf_np = np.array(bg_front)
    v_np = np.array(ventricle_1600)
    right_strip = int(1600 * 0.968)
    empty_right = bf_np[:, right_strip:, 3] < 20
    bf_np[:, right_strip:, :3] = np.where(empty_right[:, :, None], v_np[:, right_strip:, :3], bf_np[:, right_strip:, :3])
    bf_np[:, right_strip:, 3] = np.where(empty_right, 255, bf_np[:, right_strip:, 3])
    bg_front = Image.fromarray(bf_np, "RGBA")
    bg_front.save(LAYERS_DIR / "bg_2_front_pillars.png")

    if bg_mid_src:
        bg_mid_raw = Image.open(bg_mid_src).convert("RGBA")
        bg_mid_raw.save(RAW_DIR / "raw_bg_mid_heart.png")
        bg_mid_resized = bg_mid_raw.resize((1600, 900), Image.Resampling.LANCZOS)
        bg_mid = remove_white_bg_smart(bg_mid_resized, border_thresh=236, interior_thresh=246, min_interior_area=25)
        bg_mid.save(LAYERS_DIR / "bg_1_mid_heart.png")
        print(f"[BG] bg_1_mid_heart from {bg_mid_src.name}")
    else:
        # Clean fallback: extract central heart + astrolabe + arteries via difference against bg_far
        print("[BG] bg_mid_heart not found; generating clean difference-based mid layer")
        vf = np.array(ventricle_1600.convert("RGB"), dtype=np.float32)
        bf = np.array(bg_far, dtype=np.float32)
        diff = np.linalg.norm(vf - bf, axis=2)
        mask = np.clip((diff - 22.0) / 28.0, 0.0, 1.0)
        # Mask out front pillars & bottom dais
        mask *= (1.0 - bf_np[:, :, 3].astype(np.float32) / 255.0)
        # Keep heart & arteries band (y < 0.78)
        yy = np.linspace(0, 1, 900)[:, None]
        mask *= np.clip((0.79 - yy) / 0.04, 0.0, 1.0)
        mid_rgba = np.zeros((900, 1600, 4), dtype=np.uint8)
        mid_rgba[:, :, :3] = vf.astype(np.uint8)
        mid_rgba[:, :, 3] = (mask * 255.0).astype(np.uint8)
        bg_mid = Image.fromarray(mid_rgba, "RGBA")
        bg_mid.save(LAYERS_DIR / "bg_1_mid_heart.png")

    # Background composite check
    bg_comp = bg_far.convert("RGBA")
    bg_comp = Image.alpha_composite(bg_comp, bg_mid)
    bg_comp = Image.alpha_composite(bg_comp, bg_front)
    bg_check = Image.new("RGB", (1600, 900), (8, 16, 22))
    bg_check.paste(ventricle_1600.resize((800, 450), Image.Resampling.LANCZOS), (0, 225))
    bg_check.paste(bg_comp.convert("RGB").resize((800, 450), Image.Resampling.LANCZOS), (800, 225))
    bg_check.save(LAYERS_DIR / "bg_composite_check.png")

    # 3. Crop existing game parts from regalia.png & angel.png
    parts = {
        "part_halo": angel_orig.crop((629, 625, 629 + 625, 625 + 629)),
        "part_arm_mech": regalia_orig.crop((10, 0, 10 + 617, 620)),
        "part_arm_bio": regalia_orig.crop((631, 0, 631 + 623, 626)),
        "part_arm_sacred": regalia_orig.crop((0, 628, 627, 628 + 626)),
        "part_heart": regalia_orig.crop((644, 633, 644 + 598, 633 + 615)),
    }
    for pname, pimg in parts.items():
        pimg.save(LAYERS_DIR / f"{pname}.png")

    creator_orig.save(LAYERS_DIR / "creator_flat.png")
    ventricle_1600.convert("RGB").save(LAYERS_DIR / "ventricle_flat.png")

    # 4. Pack assets_data.js for zero-CORS offline file:// WebGL2 loading
    assets = {
        "bg_0_far": encode_png_b64(bg_far, (1280, 720), as_jpeg=True),
        "bg_1_mid_heart": encode_png_b64(bg_mid, (1280, 720), as_jpeg=False),
        "bg_2_front_pillars": encode_png_b64(bg_front, (1280, 720), as_jpeg=False),
        "ventricle_flat": encode_png_b64(ventricle_1600, (1280, 720), as_jpeg=True),
        "creator_flat": encode_png_b64(creator_orig, (768, 1152), as_jpeg=False),
        "layer_0_back_hoses": encode_png_b64(boss_layers["layer_0_back_hoses"], (768, 1152), as_jpeg=False),
        "layer_1_veins": encode_png_b64(boss_layers["layer_1_veins"], (768, 1152), as_jpeg=False),
        "layer_2_skirt": encode_png_b64(boss_layers["layer_2_skirt"], (768, 1152), as_jpeg=False),
        "layer_3_torso_arm": encode_png_b64(boss_layers["layer_3_torso_arm"], (768, 1152), as_jpeg=False),
        "layer_4_head_crown": encode_png_b64(boss_layers["layer_4_head_crown"], (768, 1152), as_jpeg=False),
        "part_halo": encode_png_b64(parts["part_halo"], (512, 512), as_jpeg=False),
        "part_arm_mech": encode_png_b64(parts["part_arm_mech"], (512, 512), as_jpeg=False),
        "part_arm_bio": encode_png_b64(parts["part_arm_bio"], (512, 512), as_jpeg=False),
        "part_arm_sacred": encode_png_b64(parts["part_arm_sacred"], (512, 512), as_jpeg=False),
        "part_heart": encode_png_b64(parts["part_heart"], (448, 448), as_jpeg=False),
    }
    js_path = OUT_DIR / "assets_data.js"
    js_path.write_text("window.CREATOR_ASSETS = " + json.dumps(assets) + ";\n", encoding="utf-8")
    print(f"Wrote {js_path} ({js_path.stat().st_size / (1024*1024):.2f} MB)")


if __name__ == "__main__":
    main()
