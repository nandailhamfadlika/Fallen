import os
import zipfile
import numpy as np
from PIL import Image, ImageDraw

ZIP_PATH = r"C:\Users\Aiko\.gemini\antigravity\brain\c6502ee3-6156-44c3-aea1-264fadbf9c7d\.user_uploaded\media_1797954060042_05f0f576.zip"
RAW_DIR = r"C:\Users\Aiko\.gemini\antigravity\brain\c6502ee3-6156-44c3-aea1-264fadbf9c7d\scratch\death_victory_raw"
PREVIEW_PATH = r"C:\Users\Aiko\.gemini\antigravity\brain\c6502ee3-6156-44c3-aea1-264fadbf9c7d\scratch\death_victory_preview.png"
OUT_BASE = r"a:\Game\Fallen\assets\characters"

CHAR_SPECS = {
    "aron": {
        "canvas": (560, 480),
        "cx": 280,
        "bottom_y": 408,
        "idle_h": 329,
        "idle_path": "aron/idle/idle_01.png",
    },
    "butler": {
        "canvas": (560, 480),
        "cx": 194,
        "bottom_y": 408,
        "idle_h": 334,
        "idle_path": "butler/idle/idle_01.png",
    },
    "kemet": {
        "canvas": (480, 360),
        "cx": 240,
        "bottom_y": 319,
        "idle_h": 276,
        "idle_path": "kemet/idle/idle_01.png",
    },
    "mike": {
        "canvas": (560, 480),
        "cx": 220,
        "bottom_y": 407,
        "idle_h": 334,
        "idle_path": "mike/idle/idle_01.png",
    },
    "muslan": {
        "canvas": (560, 480),
        "cx": 240,
        "bottom_y": 408,
        "idle_h": 333,
        "idle_path": "muslan/idle/idle_01.png",
    },
    "om_hami": {
        "canvas": (600, 480),
        "cx": 287,
        "bottom_y": 408,
        "idle_h": 336,
        "idle_path": "om_hami/idle/idle_01.png",
    },
    "rin": {
        "canvas": (560, 480),
        "cx": 240,
        "bottom_y": 408,
        "victory_bottom_y": 385,
        "death_bottom_y_per_frame": [394, 408, 408, 408],
        "idle_h": 283,
        "idle_path": "rin/idle/idle_01.png",
    },
    "sunkibo": {
        "canvas": (560, 480),
        "cx": 280,
        "bottom_y": 408,
        "idle_h": 311,
        "idle_path": "sunkibo/idle/idle_01.png",
    },
    "boss_p1": {
        "canvas": (640, 560),
        "cx": 250,
        "bottom_y": 490,
        "idle_h": 411,
        "idle_path": "the_first_fallen/phase1/idle/idle_01.png",
    },
    "boss_p2": {
        "canvas": (640, 560),
        "cx": 300,
        "bottom_y": 490,
        "idle_h": 410,
        "idle_path": "the_first_fallen/phase2/idle/idle_01.png",
    },
}

JOBS = [
    ("aron", "Aron_KO.png", "aron/death", "death", 0.98, 0),
    ("aron", "Aron_Victory.png", "aron/victory", "victory", 1.00, 0),
    ("butler", "Butler_KO.png", "butler/death", "death", 0.98, 0),
    ("butler", "Butler_Victory.png", "butler/victory", "victory", 1.00, 0),
    ("kemet", "Kemet_KO.png", "kemet/death", "death", 0.98, 0),
    ("kemet", "Kemet_Victory.png", "kemet/victory", "victory", 1.00, 0),
    ("mike", "Mike_KO.png", "mike/death", "death", 0.98, 0),
    ("mike", "Mike_Victory.png", "mike/victory", "victory", 1.00, 0),
    ("muslan", "Muslan_KO.png", "muslan/death", "death", 0.98, 0),
    ("muslan", "Muslan_Victory.png", "muslan/victory", "victory", 1.00, 0),
    ("om_hami", "Om_Hami_KO.png", "om_hami/death", "death", 0.98, 0),
    ("om_hami", "Om_Hami_Victory.png", "om_hami/victory", "victory", 1.00, 0),
    ("rin", "Rin_KO.png", "rin/death", "death", 0.98, 0),
    ("rin", "Rin_Victory.png", "rin/victory", "victory", 1.00, 0),
    ("sunkibo", "Sunkibo_KO.png", "sunkibo/death", "death", 0.98, 0),
    ("sunkibo", "Sunkibo_Victory.png", "sunkibo/victory", "victory", 1.00, 0),
    ("boss_p1", "First_Fallen_Phase_1_Victory.png", "the_first_fallen/phase1/victory", "victory", 1.00, 0),
    ("boss_p2", "First_Fallen_Phase_2_KO.png", "the_first_fallen/phase2/death", "death", 0.98, 0),
    ("boss_p2", "First_Fallen_Phase_2_Victory.png", "the_first_fallen/phase2/victory", "victory", 1.00, 3),
]


def widest_zero_valley_midpoint(proj: np.ndarray, lo: int, hi: int) -> int:
    """Finds midpoint of the longest contiguous zero-run inside [lo, hi]; falls back to argmin."""
    segment = proj[lo:hi]
    best_len = 0
    best_start = -1
    cur_len = 0
    cur_start = -1
    for i, val in enumerate(segment):
        if val == 0:
            if cur_len == 0:
                cur_start = i
            cur_len += 1
            if cur_len > best_len:
                best_len = cur_len
                best_start = cur_start
        else:
            cur_len = 0
    if best_len > 0:
        return lo + best_start + best_len // 2
    return lo + int(np.argmin(segment))


def clean_alpha_crop(img: Image.Image, min_alpha: int = 20) -> Image.Image:
    """Zeroes faint alpha specks (<= min_alpha) and tight-crops to remaining opaque pixels."""
    arr = np.array(img.convert("RGBA"))
    mask = arr[:, :, 3] > min_alpha
    if not np.any(mask):
        return img.convert("RGBA")
    arr[~mask, 3] = 0
    coords = np.argwhere(mask)
    y0, x0 = coords.min(axis=0)
    y1, x1 = coords.max(axis=0) + 1
    return Image.fromarray(arr[y0:y1, x0:x1], mode="RGBA")


def split_2x2(im: Image.Image) -> tuple[list[Image.Image], tuple[int, int, int]]:
    im = im.convert("RGBA")
    w, h = im.size
    arr = np.array(im)
    alpha = (arr[:, :, 3] > 20).astype(np.int32)

    row_proj = alpha.sum(axis=1)
    ry = widest_zero_valley_midpoint(row_proj, h // 3, (2 * h) // 3)

    top_col_proj = alpha[:ry, :].sum(axis=0)
    bot_col_proj = alpha[ry:, :].sum(axis=0)
    cx_top = widest_zero_valley_midpoint(top_col_proj, w // 3, (2 * w) // 3)
    cx_bot = widest_zero_valley_midpoint(bot_col_proj, w // 3, (2 * w) // 3)

    boxes = [
        (0, 0, cx_top, ry),
        (cx_top, 0, w, ry),
        (0, ry, cx_bot, h),
        (cx_bot, ry, w, h),
    ]
    frames = [clean_alpha_crop(im.crop(b)) for b in boxes]
    return frames, (ry, cx_top, cx_bot)


def clamp_int(v: int, lo: int, hi: int) -> int:
    return max(lo, min(hi, v))


def place_frame(crop_im: Image.Image, scale: float, canvas_size: tuple[int, int], cx: int, bottom_y: int) -> Image.Image:
    cw, ch = canvas_size
    nw = max(1, int(round(crop_im.width * scale)))
    nh = max(1, int(round(crop_im.height * scale)))
    resized = crop_im.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    pos_x = clamp_int(cx - nw // 2, 4, cw - nw - 4)
    pos_y = clamp_int(bottom_y - nh, 4, ch - nh - 4)
    canvas.paste(resized, (pos_x, pos_y), resized)
    return canvas


def build_preview(results: dict[str, dict[str, list[Image.Image]]]) -> None:
    char_order = [
        "aron", "butler", "kemet", "mike", "muslan",
        "om_hami", "rin", "sunkibo", "boss_p1", "boss_p2",
    ]
    thumb_w, thumb_h = 200, 165
    cols = 9  # idle + 4 death + 4 victory
    pad = 8
    header_h = 26
    sheet_w = cols * (thumb_w + pad) + pad
    sheet_h = header_h + len(char_order) * (thumb_h + pad) + pad

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (28, 30, 38, 255))
    draw = ImageDraw.Draw(sheet)

    labels = ["IDLE", "KO 1", "KO 2", "KO 3", "KO 4", "VIC 1", "VIC 2", "VIC 3", "VIC 4"]
    for i, lbl in enumerate(labels):
        draw.text((pad + i * (thumb_w + pad) + 8, 6), lbl, fill=(220, 225, 240, 255))

    for row_idx, key in enumerate(char_order):
        spec = CHAR_SPECS[key]
        cw, ch = spec["canvas"]
        base_bottom_y = spec["bottom_y"]
        y_top = header_h + pad + row_idx * (thumb_h + pad)

        idle_im = Image.open(os.path.join(OUT_BASE, spec["idle_path"])).convert("RGBA")
        if key == "kemet":
            # Show Kemet idle on its matching 480x360 virtual canvas anchored at bottom_y=319
            kc = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
            kc.paste(idle_im, ((cw - idle_im.width) // 2, base_bottom_y - idle_im.height), idle_im)
            idle_im = kc

        row_frames: list[Image.Image | None] = [idle_im]
        death_list = results.get(key, {}).get("death", [])
        vic_list = results.get(key, {}).get("victory", [])
        for i in range(4):
            row_frames.append(death_list[i] if i < len(death_list) else None)
        for i in range(4):
            row_frames.append(vic_list[i] if i < len(vic_list) else None)

        fit_scale = min(thumb_w / cw, thumb_h / ch)
        draw_w = int(round(cw * fit_scale))
        draw_h = int(round(ch * fit_scale))
        floor_offset_y = int(round(base_bottom_y * fit_scale))

        for col_idx, frm in enumerate(row_frames):
            x_left = pad + col_idx * (thumb_w + pad)
            bg_col = (44, 48, 58, 255) if col_idx == 0 else ((52, 38, 42, 255) if col_idx <= 4 else (38, 52, 46, 255))
            draw.rectangle([x_left, y_top, x_left + thumb_w - 1, y_top + thumb_h - 1], fill=bg_col)
            ox = x_left + (thumb_w - draw_w) // 2
            oy = y_top + (thumb_h - draw_h) // 2
            if frm is not None:
                thumb = frm.resize((draw_w, draw_h), Image.Resampling.LANCZOS)
                sheet.paste(thumb, (ox, oy), thumb)
            # Draw faint red floor reference line at character's bottom_y
            fy = oy + floor_offset_y
            draw.line([(x_left, fy), (x_left + thumb_w - 1, fy)], fill=(255, 80, 80, 180), width=1)
            if col_idx == 0:
                draw.text((x_left + 4, y_top + 3), key, fill=(255, 230, 120, 255))

    os.makedirs(os.path.dirname(PREVIEW_PATH), exist_ok=True)
    sheet.save(PREVIEW_PATH)
    print(f"Saved visual QC contact sheet: {PREVIEW_PATH}")


def main() -> None:
    os.makedirs(RAW_DIR, exist_ok=True)
    print(f"Extracting {ZIP_PATH} -> {RAW_DIR}")
    with zipfile.ZipFile(ZIP_PATH, "r") as z:
        z.extractall(RAW_DIR)

    results: dict[str, dict[str, list[Image.Image]]] = {}

    for spec_key, zip_name, out_rel_dir, prefix, height_mult, ref_idx in JOBS:
        spec = CHAR_SPECS[spec_key]
        src_path = os.path.join(RAW_DIR, zip_name)
        im = Image.open(src_path).convert("RGBA")
        frames, splits = split_2x2(im)

        cw, ch = spec["canvas"]
        cx = spec["cx"]
        idle_h = spec["idle_h"]
        base_bottom_y = spec["bottom_y"]

        if prefix == "victory" and "victory_bottom_y" in spec:
            frame_bottoms = [spec["victory_bottom_y"]] * 4
        elif prefix == "death" and "death_bottom_y_per_frame" in spec:
            frame_bottoms = spec["death_bottom_y_per_frame"]
        else:
            frame_bottoms = [base_bottom_y] * 4

        ref_h = frames[ref_idx].height
        base_scale = (idle_h * height_mult) / max(1, ref_h)
        max_w = max(f.width for f in frames)
        max_h = max(f.height for f in frames)
        max_bottom_cap = min(frame_bottoms) - 4
        scale = min(base_scale, (cw - 8) / max(1, max_w), max_bottom_cap / max(1, max_h))

        # Verify no individual frame overflows its own bottom_y
        for f, by in zip(frames, frame_bottoms):
            scale = min(scale, (by - 4) / max(1, f.height))

        out_dir = os.path.join(OUT_BASE, out_rel_dir)
        os.makedirs(out_dir, exist_ok=True)
        out_images = []
        print(f"=== {zip_name} -> {out_rel_dir} | splits={splits} | scale={scale:.3f} (base={base_scale:.3f}) ===")
        for idx, (f, by) in enumerate(zip(frames, frame_bottoms), start=1):
            canvas = place_frame(f, scale, (cw, ch), cx, by)
            out_path = os.path.join(out_dir, f"{prefix}_{idx:02d}.png")
            canvas.save(out_path)
            bb = canvas.getbbox()
            bw = bb[2] - bb[0] if bb else 0
            bh = bb[3] - bb[1] if bb else 0
            print(f"  {prefix}_{idx:02d}.png: raw={f.size} -> placed_bbox={bb} ({bw}x{bh}) target_by={by}")
            out_images.append(canvas)

        results.setdefault(spec_key, {})[prefix] = out_images

    build_preview(results)
    print("Done! All 19 sheets (76 frames) extracted and normalized.")


if __name__ == "__main__":
    main()
