"""Convert the 5 generated white-bg boss sprite sheets into clean RGBA PNGs
using border flood-fill (preserving internal porcelain/bone/eye whites) + edge defringing,
auto-detect the 4 modular Rect2 regions (body, part4, part5, stump), and render a
checkerboard contact sheet for visual verification.
"""
from collections import deque
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "docs" / "nb3-boss-concepts"
OUT_DIR = ROOT / "art" / "bosses"
BUILD_DIR = ROOT / "build"

ITEMS = [
    ("abyssal_whale", "abyssal_whale_boss.png"),
    ("iron_lung", "iron_lung_butcher_boss.png"),
    ("thousand_eye", "thousand_eye_aberration_boss.png"),
    ("janus_split", "janus_split_boss.png"),
    ("rogue_sculptor", "rogue_sculptor_boss.png"),
    ("black_lotus", "black_lotus_asura_boss.png"),
]


def remove_white_bg_flood(img: Image.Image) -> Image.Image:
    rgb = np.array(img.convert("RGB"), dtype=np.int16)
    h, w, _ = rgb.shape
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    cmax = np.maximum(np.maximum(r, g), b)
    cmin = np.minimum(np.minimum(r, g), b)
    sat = cmax - cmin

    # Pixels eligible to be pure/near-white background during border flood
    is_bg_cand = (cmin >= 228) & (sat <= 26)

    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if is_bg_cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy in (-1, 0, 1):
            ny = cy + dy
            if ny < 0 or ny >= h:
                continue
            for dx in (-1, 0, 1):
                if dy == 0 and dx == 0:
                    continue
                nx = cx + dx
                if 0 <= nx < w and not visited[ny, nx] and is_bg_cand[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))

    # Also remove enclosed pure-flat-white background holes (e.g. inside cable loops, struts, center socket)
    # while preserving tinted/textured porcelain, bone, and eyeballs.
    pure_white = (~visited) & (cmin >= 246) & (sat <= 8)
    pw_seen = np.zeros((h, w), dtype=bool)
    ys_pw, xs_pw = np.where(pure_white)
    for sy, sx in zip(ys_pw, xs_pw):
        if pw_seen[sy, sx]:
            continue
        comp_pts = []
        q2 = deque([(int(sy), int(sx))])
        pw_seen[sy, sx] = True
        while q2:
            cy, cx = q2.popleft()
            comp_pts.append((cy, cx))
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and not pw_seen[ny, nx] and pure_white[ny, nx]:
                    pw_seen[ny, nx] = True
                    q2.append((ny, nx))
        if len(comp_pts) >= 24:
            for cy, cx in comp_pts:
                visited[cy, cx] = True

    alpha = np.where(visited, 0, 255).astype(np.uint8)

    # Soften & defringe 1-2px halo pixels directly touching external background
    bg_mask = visited.copy()
    for step in range(2):
        # Find foreground pixels 4-adjacent to bg_mask
        adj = np.zeros((h, w), dtype=bool)
        adj[1:, :] |= bg_mask[:-1, :]
        adj[:-1, :] |= bg_mask[1:, :]
        adj[:, 1:] |= bg_mask[:, :-1]
        adj[:, :-1] |= bg_mask[:, 1:]
        ring = adj & (~bg_mask) & (alpha > 0)
        # Bright near-neutral edge pixels -> compute partial alpha & decontaminate white
        lum = (r * 0.299 + g * 0.587 + b * 0.114)
        bright_edge = ring & (lum > 185) & (sat < 48)
        ys, xs = np.where(bright_edge)
        for y, x in zip(ys, xs):
            t = np.clip((248.0 - float(lum[y, x])) / (248.0 - 185.0), 0.0, 1.0)
            new_a = int(round(t * 255.0))
            if new_a < 16:
                alpha[y, x] = 0
                bg_mask[y, x] = True
            else:
                alpha[y, x] = min(int(alpha[y, x]), new_a)
                # Decontaminate white background bleed: C_fg = (C - (1-a)*255) / a
                af = alpha[y, x] / 255.0
                for c_i in range(3):
                    val = (float(rgb[y, x, c_i]) - (1.0 - af) * 255.0) / max(0.25, af)
                    rgb[y, x, c_i] = int(np.clip(round(val), 0, 255))

    # Zero out RGB wherever alpha < 16
    alpha[alpha < 16] = 0
    rgb[alpha == 0] = 0

    out = np.dstack([rgb.astype(np.uint8), alpha])
    return Image.fromarray(out, mode="RGBA")


def detect_four_parts(rgba: Image.Image) -> dict:
    arr = np.array(rgba)
    h, w, _ = arr.shape
    fg = arr[:, :, 3] > 24

    # Find connected components (4-neighborhood)
    comp = np.zeros((h, w), dtype=np.int32)
    cur = 0
    boxes = []
    for y in range(h):
        for x in range(w):
            if fg[y, x] and comp[y, x] == 0:
                cur += 1
                q = deque([(y, x)])
                comp[y, x] = cur
                x0 = x1 = x
                y0 = y1 = y
                area = 0
                while q:
                    cy, cx = q.popleft()
                    area += 1
                    if cx < x0: x0 = cx
                    if cx > x1: x1 = cx
                    if cy < y0: y0 = cy
                    if cy > y1: y1 = cy
                    if cy > 0 and fg[cy - 1, cx] and comp[cy - 1, cx] == 0:
                        comp[cy - 1, cx] = cur; q.append((cy - 1, cx))
                    if cy + 1 < h and fg[cy + 1, cx] and comp[cy + 1, cx] == 0:
                        comp[cy + 1, cx] = cur; q.append((cy + 1, cx))
                    if cx > 0 and fg[cy, cx - 1] and comp[cy, cx - 1] == 0:
                        comp[cy, cx - 1] = cur; q.append((cy, cx - 1))
                    if cx + 1 < w and fg[cy, cx + 1] and comp[cy, cx + 1] == 0:
                        comp[cy, cx + 1] = cur; q.append((cy, cx + 1))
                if area >= 20:
                    boxes.append([x0, y0, x1, y1, area])

    # Sort by area descending; top 4 largest components are the 4 main modules
    boxes.sort(key=lambda b: b[4], reverse=True)
    seeds = [b[:4] for b in boxes[:4]]

    # Assign remaining smaller fragments (sparks, shards, drops) to nearest seed box
    def box_dist(b, s):
        dx = max(0, s[0] - b[2], b[0] - s[2])
        dy = max(0, s[1] - b[3], b[1] - s[3])
        return (dx * dx + dy * dy) ** 0.5

    for b in boxes[4:]:
        dists = [box_dist(b, s) for s in seeds]
        best_i = int(np.argmin(dists))
        if dists[best_i] <= 120.0:
            s = seeds[best_i]
            s[0] = min(s[0], b[0])
            s[1] = min(s[1], b[1])
            s[2] = max(s[2], b[2])
            s[3] = max(s[3], b[3])

    # Classify the 4 boxes by layout:
    # body = leftmost center X
    # among remaining 3: part4 = topmost center Y
    # among remaining 2: part5 = left center X, stump = right center X
    def cx_of(b): return (b[0] + b[2]) * 0.5
    def cy_of(b): return (b[1] + b[3]) * 0.5

    seeds_sorted_x = sorted(seeds, key=cx_of)
    body = seeds_sorted_x[0]
    right3 = seeds_sorted_x[1:]
    right3_sorted_y = sorted(right3, key=cy_of)
    part4 = right3_sorted_y[0]
    bottom2 = sorted(right3_sorted_y[1:], key=cx_of)
    part5, stump = bottom2[0], bottom2[1]

    def to_rect(b):
        x0 = max(0, b[0])
        y0 = max(0, b[1])
        x1 = min(w - 1, b[2])
        y1 = min(h - 1, b[3])
        return [int(x0), int(y0), int(x1 - x0 + 1), int(y1 - y0 + 1)]

    return {
        "size": [w, h],
        "body": to_rect(body),
        "part4": to_rect(part4),
        "part5": to_rect(part5),
        "stump": to_rect(stump),
    }


def make_checker(w: int, h: int, cell: int = 16) -> Image.Image:
    ys = (np.arange(h) // cell)[:, None]
    xs = (np.arange(w) // cell)[None, :]
    pat = ((xs + ys) % 2 == 0)
    bg = np.where(pat[:, :, None], np.array([46, 50, 62], dtype=np.uint8), np.array([34, 38, 48], dtype=np.uint8))
    return Image.fromarray(bg, mode="RGB")


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    BUILD_DIR.mkdir(parents=True, exist_ok=True)

    meta = {}
    tiles = []
    colors = {
        "body": (90, 235, 140),
        "part4": (255, 195, 70),
        "part5": (90, 210, 255),
        "stump": (255, 95, 110),
    }

    for key, fname in ITEMS:
        src = Image.open(SRC_DIR / fname)
        rgba = remove_white_bg_flood(src)
        out_path = OUT_DIR / f"{key}.png"
        rgba.save(out_path, "PNG")

        arr = np.array(rgba)
        mean_a = float(arr[:, :, 3].mean()) / 255.0
        corners = [int(arr[0, 0, 3]), int(arr[0, -1, 3]), int(arr[-1, 0, 3]), int(arr[-1, -1, 3])]
        rects = detect_four_parts(rgba)
        rects["mean_alpha"] = round(mean_a, 4)
        rects["corners"] = corners
        meta[key] = rects
        print(f"{key}: size={rects['size']} mean_alpha={mean_a:.3f} corners={corners}")
        for pk in ("body", "part4", "part5", "stump"):
            print(f"  {pk}: Rect2{tuple(rects[pk])}")

        # Build preview tile (800x450)
        tw, th = 800, 450
        chk = make_checker(tw, th, 14)
        resized = rgba.resize((tw, th), Image.Resampling.LANCZOS)
        chk.paste(resized, (0, 0), resized)
        draw = ImageDraw.Draw(chk)
        sx = tw / rects["size"][0]
        sy = th / rects["size"][1]
        for pk in ("body", "part4", "part5", "stump"):
            x, y, rw, rh = rects[pk]
            box = [x * sx, y * sy, (x + rw) * sx, (y + rh) * sy]
            draw.rectangle(box, outline=colors[pk], width=2)
            draw.text((box[0] + 4, box[1] + 2), f"{key}:{pk}", fill=colors[pk])
        tiles.append(chk)

    # Assemble 2-column x 3-row contact sheet
    sheet = Image.new("RGB", (1600, 450 * 3), (20, 22, 28))
    for i, tile in enumerate(tiles):
        sheet.paste(tile, ((i % 2) * 800, (i // 2) * 450))
    check_path = BUILD_DIR / "boss_variants_check.png"
    sheet.save(check_path, "PNG")
    (BUILD_DIR / "boss_variants_rects.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("WROTE:", check_path)


if __name__ == "__main__":
    main()
