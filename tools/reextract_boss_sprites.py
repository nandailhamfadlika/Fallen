import os
import numpy as np
from PIL import Image
from collections import deque

BASE_DIR = r"a:\Game\Fallen\assets\characters\the_first_fallen"
CANVAS_W = 640
CANVAS_H = 560
BASELINE_Y = 490


def build_foreground_mask(rgb: np.ndarray, bg_rgb: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """
    1) Flood-fill from image borders to remove outer background.
    2) Detect flat uniform interior holes matching bg_rgb (between legs, arms, chains, cape)
       without touching textured armor or hair.
    3) Defringe 1px JPEG halo around background boundaries.
    """
    h, w, _ = rgb.shape
    diff = np.max(np.abs(rgb.astype(np.float32) - bg_rgb.astype(np.float32)), axis=2)
    sat = np.max(rgb, axis=2).astype(np.int16) - np.min(rgb, axis=2).astype(np.int16)

    # Outer flood fill
    bg_mask = np.zeros((h, w), dtype=bool)
    q = deque()
    tol_outer = 26.0

    for x in range(w):
        if diff[0, x] <= tol_outer:
            bg_mask[0, x] = True
            q.append((0, x))
        if diff[h - 1, x] <= tol_outer and not bg_mask[h - 1, x]:
            bg_mask[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if diff[y, 0] <= tol_outer and not bg_mask[y, 0]:
            bg_mask[y, 0] = True
            q.append((y, 0))
        if diff[y, w - 1] <= tol_outer and not bg_mask[y, w - 1]:
            bg_mask[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and not bg_mask[ny, nx]:
                if diff[ny, nx] <= tol_outer and sat[ny, nx] <= 22:
                    bg_mask[ny, nx] = True
                    q.append((ny, nx))

    # Interior hole removal: find connected components of candidate bg pixels not yet in bg_mask
    cand = (~bg_mask) & (diff <= 18.0) & (sat <= 14)
    visited = np.zeros((h, w), dtype=bool)
    ys, xs = np.where(cand)
    for sy, sx in zip(ys, xs):
        if visited[sy, sx]:
            continue
        comp = []
        cq = deque([(int(sy), int(sx))])
        visited[sy, sx] = True
        while cq:
            cy, cx = cq.popleft()
            comp.append((cy, cx))
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and cand[ny, nx]:
                    visited[ny, nx] = True
                    cq.append((ny, nx))
        # Only remove if it's a genuine uniform background pocket (>= 12 px and low color variance)
        if len(comp) >= 12:
            pts = np.array(comp)
            vals = rgb[pts[:, 0], pts[:, 1]].astype(np.float32)
            if np.mean(np.std(vals, axis=0)) < 10.0:
                bg_mask[pts[:, 0], pts[:, 1]] = True

    # 1px JPEG halo defringe: pixels touching bg_mask that are still close to bg_rgb
    padded = np.pad(bg_mask, 1, mode="constant", constant_values=True)
    touches_bg = (
        padded[:-2, 1:-1] | padded[2:, 1:-1] |
        padded[1:-1, :-2] | padded[1:-1, 2:]
    )
    halo = (~bg_mask) & touches_bg & (diff <= 42.0) & (sat <= 18)
    bg_mask = bg_mask | halo

    # Remove tiny isolated foreground specks (< 8 px)
    fg = ~bg_mask
    alpha = np.where(fg, 255, 0).astype(np.uint8)
    rgba = np.dstack([rgb, alpha])
    return fg, rgba


def extract_frames_by_components(rgba: np.ndarray, fg: np.ndarray, n_expected: int) -> list[tuple[Image.Image, int]]:
    """
    Finds connected components in foreground, selects the n_expected largest main bodies,
    and merges smaller floating fragments (sparks, chains, sword tips) into the nearest body horizontally.
    Returns list of (cropped_RGBA_image, body_center_x_in_crop).
    """
    h, w = fg.shape
    labels = np.zeros((h, w), dtype=np.int32)
    comps = []  # (label_id, area, x0, y0, x1, y1, cx)
    cur_label = 0

    # Downsample 2x for super fast connected-component labeling on 3168x1344 sheets
    step = 2 if w > 1500 else 1
    fg_s = fg[::step, ::step]
    hs, ws = fg_s.shape
    vis = np.zeros((hs, ws), dtype=bool)
    comp_boxes = []

    ys, xs = np.where(fg_s)
    for sy, sx in zip(ys, xs):
        if vis[sy, sx]:
            continue
        q = deque([(int(sy), int(sx))])
        vis[sy, sx] = True
        min_x = max_x = int(sx)
        min_y = max_y = int(sy)
        area = 0
        sum_x = 0
        while q:
            cy, cx = q.popleft()
            area += 1
            sum_x += cx
            if cx < min_x: min_x = cx
            if cx > max_x: max_x = cx
            if cy < min_y: min_y = cy
            if cy > max_y: max_y = cy
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    if dy == 0 and dx == 0:
                        continue
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < hs and 0 <= nx < ws and not vis[ny, nx] and fg_s[ny, nx]:
                        vis[ny, nx] = True
                        q.append((ny, nx))
        if area * (step * step) >= 20:  # ignore tiny specks
            comp_boxes.append({
                "area": area * (step * step),
                "x0": max(0, min_x * step - step),
                "y0": max(0, min_y * step - step),
                "x1": min(w, (max_x + 1) * step + step),
                "y1": min(h, (max_y + 1) * step + step),
                "cx": (sum_x / area) * step,
            })

    # Pick top n_expected largest components as main character bodies, sort left-to-right
    comp_boxes.sort(key=lambda c: c["area"], reverse=True)
    mains = sorted(comp_boxes[:n_expected], key=lambda c: c["cx"])
    frags = comp_boxes[n_expected:]

    # Group fragments into nearest main body using EDGE-TO-EDGE horizontal distance
    groups = [[m] for m in mains]
    for fr in frags:
        def edge_dist(m_box: dict) -> float:
            if fr["x1"] < m_box["x0"]:
                return float(m_box["x0"] - fr["x1"])
            if fr["x0"] > m_box["x1"]:
                return float(fr["x0"] - m_box["x1"])
            return 0.0
        best_i = min(range(len(mains)), key=lambda i: (edge_dist(mains[i]), abs(fr["cx"] - mains[i]["cx"])))
        groups[best_i].append(fr)

    # Also build an isolation mask per group so neighboring bodies don't bleed into bounding box
    results = []
    for i, grp in enumerate(groups):
        gx0 = min(c["x0"] for c in grp)
        gy0 = min(c["y0"] for c in grp)
        gx1 = max(c["x1"] for c in grp)
        gy1 = max(c["y1"] for c in grp)

        crop_rgba = rgba[gy0:gy1, gx0:gx1].copy()
        # Mask out pixels belonging to OTHER main bodies if their bounding boxes overlap
        for j, other_m in enumerate(mains):
            if j == i:
                continue
            ox0 = max(0, other_m["x0"] - gx0)
            oy0 = max(0, other_m["y0"] - gy0)
            ox1 = min(gx1 - gx0, other_m["x1"] - gx0)
            oy1 = min(gy1 - gy0, other_m["y1"] - gy0)
            if ox0 < ox1 and oy0 < oy1:
                # Only clear pixels closer to other_m center than our main center
                my_cx = mains[i]["cx"] - gx0
                oth_cx = other_m["cx"] - gx0
                xs_grid = np.arange(ox0, ox1)
                clear_cols = xs_grid[np.abs(xs_grid - oth_cx) < np.abs(xs_grid - my_cx)]
                if len(clear_cols) > 0:
                    crop_rgba[oy0:oy1, clear_cols, 3] = 0

        # Tight crop after cleaning
        a = crop_rgba[:, :, 3]
        ry, rx = np.where(a > 10)
        if len(ry) == 0:
            results.append((Image.fromarray(crop_rgba, "RGBA"), crop_rgba.shape[1] // 2))
            continue
        tx0, tx1 = int(rx.min()), int(rx.max()) + 1
        ty0, ty1 = int(ry.min()), int(ry.max()) + 1
        tight = crop_rgba[ty0:ty1, tx0:tx1]
        body_cx_in_tight = int(round((mains[i]["cx"] - gx0) - tx0))
        results.append((Image.fromarray(tight, "RGBA"), body_cx_in_tight))

    return results


def process_sheet(src_path: str, n_expected: int, out_paths: list[str], target_h: float, is_jump: bool = False, grid: tuple[int, int] | None = None) -> None:
    print(f"Re-extracting {os.path.basename(src_path)} -> {len(out_paths)} frames (target_h={target_h})...")
    raw_im = Image.open(src_path).convert("RGB")
    rgb = np.array(raw_im)
    border = np.concatenate([
        rgb[:10, :].reshape(-1, 3),
        rgb[-10:, :].reshape(-1, 3),
        rgb[:, :10].reshape(-1, 3),
        rgb[:, -10:].reshape(-1, 3),
    ], axis=0)
    bg_rgb = np.median(border, axis=0)

    fg, rgba = build_foreground_mask(rgb, bg_rgb)
    if grid:
        rows, cols = grid
        h, w = fg.shape
        row_h = h // rows
        col_w = w // cols
        frames = []
        for r in range(rows):
            for c in range(cols):
                if len(frames) >= len(out_paths):
                    break
                y0, y1 = r * row_h, (r + 1) * row_h if r < rows - 1 else h
                x0, x1 = c * col_w, (c + 1) * col_w if c < cols - 1 else w
                cell_rgba = rgba[y0:y1, x0:x1]
                a = cell_rgba[:, :, 3]
                ry, rx = np.where(a > 10)
                if len(ry) == 0:
                    continue
                tx0, tx1 = int(rx.min()), int(rx.max()) + 1
                ty0, ty1 = int(ry.min()), int(ry.max()) + 1
                tight = cell_rgba[ty0:ty1, tx0:tx1]
                frames.append((Image.fromarray(tight, "RGBA"), tight.shape[1] // 2))
    else:
        frames = extract_frames_by_components(rgba, fg, n_expected)

    # Compute ONE consistent scale for the entire sheet based on median/upright height
    heights = [im.height for im, _ in frames]
    ref_h = float(np.max(heights)) if is_jump else float(np.median(heights))
    scale = target_h / max(1.0, ref_h)

    for idx, (frame_im, body_cx) in enumerate(frames):
        nw = max(1, int(round(frame_im.width * scale)))
        nh = max(1, int(round(frame_im.height * scale)))
        scaled = frame_im.resize((nw, nh), Image.Resampling.LANCZOS)
        scaled_cx = int(round(body_cx * scale))

        canvas = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
        target_bottom = BASELINE_Y - 50 if (is_jump and idx in (1, 2)) else BASELINE_Y
        pos_y = max(4, min(CANVAS_H - nh, target_bottom - nh))
        pos_x = max(4, min(CANVAS_W - nw - 4, 260 - scaled_cx))

        canvas.paste(scaled, (pos_x, pos_y), scaled)
        out_p = out_paths[idx]
        os.makedirs(os.path.dirname(out_p), exist_ok=True)
        canvas.save(out_p)
        print(f"  Saved {os.path.relpath(out_p, BASE_DIR)}: scaled={scaled.size}, pos=({pos_x},{pos_y})")


def main() -> None:
    p1_src = os.path.join(BASE_DIR, "extracted_p1")
    p1_dst = os.path.join(BASE_DIR, "phase1")
    p1_h = 410.0

    process_sheet(os.path.join(p1_src, "First Fallen Idle.jpg"), 4,
                  [os.path.join(p1_dst, f"idle/idle_{i+1:02d}.png") for i in range(4)], p1_h)
    process_sheet(os.path.join(p1_src, "First Fallen Run.jpeg"), 3,
                  [os.path.join(p1_dst, f"run/run_{i+1:02d}.png") for i in range(3)], p1_h * 0.85, grid=(2, 2))
    process_sheet(os.path.join(p1_src, "First Fallen Jump.jpeg"), 4,
                  [os.path.join(p1_dst, f"jump/{n}.png") for n in ("jump_rise", "jump_apex", "jump_fall", "jump_land")],
                  p1_h, is_jump=True)
    process_sheet(os.path.join(p1_src, "First Fallen Wall.jpeg"), 3,
                  [os.path.join(p1_dst, f"wall/{n}.png") for n in ("wall_01", "wall_slide", "wall_03")], p1_h * 0.96)
    process_sheet(os.path.join(p1_src, "First Fallen Hit 1.jpeg"), 3,
                  [os.path.join(p1_dst, f"combo/combo_01_{s}.png") for s in ("windup", "strike", "recover")], p1_h * 0.96)
    process_sheet(os.path.join(p1_src, "First Fallen Hit 2.jpg"), 3,
                  [os.path.join(p1_dst, f"combo/combo_02_{s}.png") for s in ("windup", "strike", "recover")], p1_h * 0.98)
    process_sheet(os.path.join(p1_src, "First Fallen Hit 3.jpg"), 3,
                  [os.path.join(p1_dst, f"combo/combo_03_{s}.png") for s in ("windup", "strike", "recover")], p1_h * 1.02)
    process_sheet(os.path.join(p1_src, "First Fallen Hurt.jpg"), 3,
                  [os.path.join(p1_dst, f"hurt/hurt_{i+1:02d}.png") for i in range(3)], p1_h * 0.96)

    p2_src = os.path.join(BASE_DIR, "extracted_p2")
    p2_dst = os.path.join(BASE_DIR, "phase2")
    p2_h = 440.0

    process_sheet(os.path.join(p2_src, "The first fallen phase 2 idle.jpg"), 4,
                  [os.path.join(p2_dst, f"idle/idle_{i+1:02d}.png") for i in range(4)], p2_h)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 walk.jpg"), 4,
                  [os.path.join(p2_dst, f"walk/walk_{i+1:02d}.png") for i in range(4)], p2_h * 0.96)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 jump.jpg"), 4,
                  [os.path.join(p2_dst, f"jump/{n}.png") for n in ("jump_rise", "jump_apex", "jump_fall", "jump_land")],
                  p2_h, is_jump=True)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 wall.jpg"), 3,
                  [os.path.join(p2_dst, f"wall/{n}.png") for n in ("wall_01", "wall_slide", "wall_03")], p2_h * 0.96)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 hit 1.jpg"), 3,
                  [os.path.join(p2_dst, f"combo/combo_01_{s}.png") for s in ("windup", "strike", "recover")], p2_h * 0.98)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 hit 2.jpg"), 3,
                  [os.path.join(p2_dst, f"combo/combo_02_{s}.png") for s in ("windup", "strike", "recover")], p2_h * 1.02)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 hit 3.jpg"), 3,
                  [os.path.join(p2_dst, f"combo/combo_03_{s}.png") for s in ("windup", "strike", "recover")], p2_h * 1.04)
    process_sheet(os.path.join(p2_src, "The first fallen phase 2 hurt.jpg"), 3,
                  [os.path.join(p2_dst, f"hurt/hurt_{i+1:02d}.png") for i in range(3)], p2_h * 0.96)

    print("Boss Phase 1 & Phase 2 re-extraction complete!")


if __name__ == "__main__":
    main()
