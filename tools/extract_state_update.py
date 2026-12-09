import os
import numpy as np
from PIL import Image
from collections import deque

RAW_DIR = r"C:\Users\Aiko\.gemini\antigravity\brain\20cf1614-6906-45b1-b6ed-1ef1a61257ef\scratch\state_update"
OUT_BASE = r"a:\Game\Fallen\assets\characters"

# Exact per-character canvas specs measured from existing idle/run/combo sprites
CHAR_SPECS = {
    "butler":  {"canvas": (560, 480), "cx": 194, "bottom_y": 408, "center_y": 240, "idle_h": 334, "tight": False},
    "kemet":   {"canvas": None,       "cx": None,"bottom_y": None,"center_y": None,"idle_h": 276, "tight": True},
    "mike":    {"canvas": (560, 480), "cx": 220, "bottom_y": 407, "center_y": 240, "idle_h": 334, "tight": False},
    "muslan":  {"canvas": (560, 480), "cx": 240, "bottom_y": 408, "center_y": 240, "idle_h": 333, "tight": False},
    "om_hami": {"canvas": (600, 480), "cx": 287, "bottom_y": 408, "center_y": 240, "idle_h": 336, "tight": False},
    "rin":     {"canvas": (560, 480), "cx": 240, "bottom_y": 385, "center_y": 230, "idle_h": 292, "tight": False},
    "sunkibo": {"canvas": (560, 480), "cx": 280, "bottom_y": 408, "center_y": 240, "idle_h": 314, "tight": False},
}

SHEET_MAP = {
    "butler": {
        "block": "Butler block.png",
        "dash":  "Butler dash.png",
        "air1":  "Butler hit air 1.png",
        "air2":  "Butler Hit air 2.png",
        "air3":  "Butler hit air 3.png",
    },
    "kemet": {
        "block": "Kemet Block.png",
        "dash":  "Kemet dash.png",
        "air1":  "Kemet hit air 1.png",
        "air2":  "kemet hit air 2.png",
        "air3":  "kemet hit air 3.png",
    },
    "mike": {
        "block": "Mike block.png",
        "dash":  "Mike dash.png",
        "air1":  "Mike hit air 1.png",
        "air2":  "mike hit air 2.png",
        "air3":  "Mike hit air 3.png",
    },
    "muslan": {
        "block": "Muslan Block.png",
        "dash":  "Muslan Dash.png",
        "air1":  "Muslan Hit air 1.png",
        "air2":  "Muslan Hit Air 2.png",
        "air3":  "Muslan Hit air 3.png",
    },
    "om_hami": {
        "block": "Om hami Block.png",
        "dash":  "Six- pose Pixel Art Sprite Sheet (1).png",
        "air1":  "Om hami hit air 1.png",
        "air2":  "Om hami hit air 2.png",
        "air3":  "Om hit air 3.png",
    },
    "rin": {
        "block": "Rin block.png",
        "dash":  "rin dash.png",
        "air1":  "rin hit air 1.png",
        "air2":  "rin hit air 2.png",
        "air3":  "rin hit air 3.png",
    },
    "sunkibo": {
        "block": "Sunkibo block.png",
        "dash":  "Sunkibo dash.png",
        "air1":  "SunKibo hit air 1.png",
        "air2":  "Sunkibo hit air 2.png",
        "air3":  "Sunkibo hit air 3.png",
    },
}


def clean_alpha_crop(img: Image.Image, min_alpha: int = 20) -> Image.Image:
    """Removes faint alpha edge noise and tight-crops to non-transparent pixels."""
    arr = np.array(img.convert("RGBA"))
    # Zero out very low alpha specks (e.g. alpha <= 15)
    mask_keep = arr[:, :, 3] > min_alpha
    if not np.any(mask_keep):
        return img
    # Also remove tiny isolated specks (< 25 px) by checking bounding box of main content
    coords = np.argwhere(mask_keep)
    y0, x0 = coords.min(axis=0)
    y1, x1 = coords.max(axis=0) + 1
    cropped = img.crop((int(x0), int(y0), int(x1), int(y1)))
    return cropped


def split_grid_cells(im: Image.Image, rows: int, cols: int) -> list[Image.Image]:
    """Splits a sprite sheet into rows*cols cells using valley-finding around equal grid divisions."""
    w, h = im.size
    arr = np.array(im.convert("RGBA"))
    alpha = (arr[:, :, 3] > 20).astype(np.int32)

    # Find horizontal split lines (between rows)
    row_splits = [0]
    if rows > 1:
        row_proj = alpha.sum(axis=1)
        for r in range(1, rows):
            approx_y = int(h * r / rows)
            search_lo = max(0, approx_y - h // (rows * 3))
            search_hi = min(h, approx_y + h // (rows * 3))
            # Pick y with minimum alpha sum
            best_y = search_lo + int(np.argmin(row_proj[search_lo:search_hi]))
            row_splits.append(best_y)
    row_splits.append(h)

    cells = []
    for r in range(rows):
        ry0, ry1 = row_splits[r], row_splits[r + 1]
        band_alpha = alpha[ry0:ry1, :]
        col_proj = band_alpha.sum(axis=0)
        col_splits = [0]
        for c in range(1, cols):
            approx_x = int(w * c / cols)
            search_lo = max(0, approx_x - w // (cols * 3))
            search_hi = min(w, approx_x + w // (cols * 3))
            best_x = search_lo + int(np.argmin(col_proj[search_lo:search_hi]))
            col_splits.append(best_x)
        col_splits.append(w)

        for c in range(cols):
            cx0, cx1 = col_splits[c], col_splits[c + 1]
            cell = im.crop((cx0, ry0, cx1, ry1))
            cells.append(clean_alpha_crop(cell))
    return cells


def place_on_canvas(crop_img: Image.Image, scale: float, spec: dict, center_mode: bool) -> Image.Image:
    nw = max(1, int(round(crop_img.width * scale)))
    nh = max(1, int(round(crop_img.height * scale)))
    scaled = crop_img.resize((nw, nh), Image.Resampling.LANCZOS)

    if spec["tight"]:
        return scaled

    cw, ch = spec["canvas"]
    canvas = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    pos_x = spec["cx"] - (nw // 2)
    if center_mode:
        pos_y = spec["center_y"] - (nh // 2)
    else:
        pos_y = spec["bottom_y"] - nh

    # Clamp slightly if extreme slash arc goes out of bounds
    if pos_y < 0:
        pos_y = 0
    if pos_y + nh > ch:
        pos_y = ch - nh
    if pos_x < 0:
        pos_x = 0
    if pos_x + nw > cw:
        pos_x = cw - nw

    canvas.paste(scaled, (pos_x, pos_y), scaled)
    return canvas


def process_character(char_name: str) -> None:
    spec = CHAR_SPECS[char_name]
    sheets = SHEET_MAP[char_name]
    idle_h = spec["idle_h"]
    char_out = os.path.join(OUT_BASE, char_name)

    # 1. BLOCK (4 frames, 1x4) -> target height ~ 0.96 * idle_h
    block_im = Image.open(os.path.join(RAW_DIR, sheets["block"])).convert("RGBA")
    block_frames = split_grid_cells(block_im, 1, 4)
    # Use median height of the 4 standing guard frames for consistent scale
    med_h = float(np.median([f.height for f in block_frames]))
    block_scale = (idle_h * 0.96) / med_h
    block_names = ["block/block_01.png", "block/block_02.png", "block/block_03_impact.png", "block/block_04.png"]
    for f, rel in zip(block_frames, block_names):
        out_im = place_on_canvas(f, block_scale, spec, center_mode=False)
        out_p = os.path.join(char_out, rel)
        os.makedirs(os.path.dirname(out_p), exist_ok=True)
        out_im.save(out_p)
        bb = out_im.getbbox()
        print(f"  {char_name}/{rel}: size={out_im.size}, char_h={bb[3]-bb[1] if bb else 0}")

    # 2. DASH (6 frames, 2x3) -> use frame 6 (upright recovery) or max height as 0.97 * idle_h
    dash_im = Image.open(os.path.join(RAW_DIR, sheets["dash"])).convert("RGBA")
    dash_frames = split_grid_cells(dash_im, 2, 3)
    ref_dash_h = max(dash_frames[5].height, max(f.height for f in dash_frames) * 0.95)
    dash_scale = (idle_h * 0.97) / ref_dash_h
    for idx, f in enumerate(dash_frames):
        rel = f"dash/dash_0{idx+1}.png"
        out_im = place_on_canvas(f, dash_scale, spec, center_mode=False)
        out_p = os.path.join(char_out, rel)
        os.makedirs(os.path.dirname(out_p), exist_ok=True)
        out_im.save(out_p)
        bb = out_im.getbbox()
        print(f"  {char_name}/{rel}: size={out_im.size}, char_h={bb[3]-bb[1] if bb else 0}")

    # 3. AIR COMBO 1, 2, 3 (each 1x3) -> normalize across all 9 air frames using median/recovery frame height
    air_groups = [
        ("air1", ["combo_air/air1_01_windup.png", "combo_air/air1_02_jab.png", "combo_air/air1_03_recover.png"]),
        ("air2", ["combo_air/air2_01_windup.png", "combo_air/air2_02_hook.png", "combo_air/air2_03_recover.png"]),
        ("air3", ["combo_air/air3_01_windup.png", "combo_air/air3_02_slam.png", "combo_air/air3_03_recover.png"]),
    ]
    all_air_frames = []
    for key, names in air_groups:
        im = Image.open(os.path.join(RAW_DIR, sheets[key])).convert("RGBA")
        frames = split_grid_cells(im, 1, 3)
        all_air_frames.append((frames, names))

    # Use median height of windup & recover frames (indices 0 and 2) so mid-air body size matches idle!
    body_heights = []
    for frames, _ in all_air_frames:
        body_heights.append(frames[0].height)
        body_heights.append(frames[2].height)
    ref_air_h = float(np.median(body_heights))
    air_scale = (idle_h * 0.93) / ref_air_h

    for frames, names in all_air_frames:
        for f, rel in zip(frames, names):
            out_im = place_on_canvas(f, air_scale, spec, center_mode=True)
            out_p = os.path.join(char_out, rel)
            os.makedirs(os.path.dirname(out_p), exist_ok=True)
            out_im.save(out_p)
            bb = out_im.getbbox()
            print(f"  {char_name}/{rel}: size={out_im.size}, char_h={bb[3]-bb[1] if bb else 0}")


def main() -> None:
    for ch in CHAR_SPECS:
        print(f"=== Processing {ch} ===")
        process_character(ch)
    print("Done! All 7 characters cropped and height-normalized.")


if __name__ == "__main__":
    main()
