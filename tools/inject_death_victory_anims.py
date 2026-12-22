import os
import re

SCENE_DIR = r"a:\Game\Fallen\src\characters"

PLAYABLE_CHARS = [
    ("Aron.tscn", "aron"),
    ("Butler.tscn", "butler"),
    ("Kemet.tscn", "kemet"),
    ("Mike.tscn", "mike"),
    ("Muslan.tscn", "muslan"),
    ("OmHami.tscn", "om_hami"),
    ("Rin.tscn", "rin"),
    ("Sunkibo.tscn", "sunkibo"),
]

PLAYABLE_TEXTURES = [
    ("dv01_death01", "death/death_01.png"),
    ("dv02_death02", "death/death_02.png"),
    ("dv03_death03", "death/death_03.png"),
    ("dv04_death04", "death/death_04.png"),
    ("dv05_vic01", "victory/victory_01.png"),
    ("dv06_vic02", "victory/victory_02.png"),
    ("dv07_vic03", "victory/victory_03.png"),
    ("dv08_vic04", "victory/victory_04.png"),
]

BOSS_TEXTURES = [
    ("dv01_p1vic01", "phase1/victory/victory_01.png"),
    ("dv02_p1vic02", "phase1/victory/victory_02.png"),
    ("dv03_p1vic03", "phase1/victory/victory_03.png"),
    ("dv04_p1vic04", "phase1/victory/victory_04.png"),
    ("dv05_p2death01", "phase2/death/death_01.png"),
    ("dv06_p2death02", "phase2/death/death_02.png"),
    ("dv07_p2death03", "phase2/death/death_03.png"),
    ("dv08_p2death04", "phase2/death/death_04.png"),
    ("dv09_p2vic01", "phase2/victory/victory_01.png"),
    ("dv10_p2vic02", "phase2/victory/victory_02.png"),
    ("dv11_p2vic03", "phase2/victory/victory_03.png"),
    ("dv12_p2vic04", "phase2/victory/victory_04.png"),
]


def recompute_load_steps(text: str) -> str:
    n_ext = len(re.findall(r"^\[ext_resource ", text, re.MULTILINE))
    n_sub = len(re.findall(r"^\[sub_resource ", text, re.MULTILINE))
    load_steps = n_ext + n_sub + 1
    return re.sub(r"load_steps=\d+", f"load_steps={load_steps}", text, count=1)


def make_texture_anim(sub_id: str, res_name: str, length: float, times: list[float], ext_ids: list[str]) -> str:
    times_str = ", ".join(str(t) for t in times)
    trans_str = ", ".join("1" for _ in ext_ids)
    vals_str = ", ".join(f'ExtResource("{eid}")' for eid in ext_ids)
    return f'''[sub_resource type="Animation" id="{sub_id}"]
resource_name = "{res_name}"
length = {length}
step = 0.02
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array({times_str}),
"transitions": PackedFloat32Array({trans_str}),
"update": 1,
"values": [{vals_str}]
}}

'''


def inject_playable(tscn_name: str, char_folder: str) -> None:
    path = os.path.join(SCENE_DIR, tscn_name)
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    if 'id="Animation_death"' in text and 'id="Animation_victory"' in text:
        print(f"Skipping {tscn_name} (already has death & victory)")
        return

    ext_lines = [
        f'[ext_resource type="Texture2D" path="res://assets/characters/{char_folder}/{rel}" id="{eid}"]'
        for eid, rel in PLAYABLE_TEXTURES
    ]
    ext_block = "\n".join(ext_lines) + "\n\n"

    first_sub = text.find("[sub_resource")
    assert first_sub != -1, f"No [sub_resource in {tscn_name}"
    text = text[:first_sub] + ext_block + text[first_sub:]

    anim_block = (
        make_texture_anim(
            "Animation_death",
            "death",
            0.64,
            [0.0, 0.14, 0.3, 0.46],
            ["dv01_death01", "dv02_death02", "dv03_death03", "dv04_death04"],
        )
        + make_texture_anim(
            "Animation_victory",
            "victory",
            0.8,
            [0.0, 0.2, 0.4, 0.6],
            ["dv05_vic01", "dv06_vic02", "dv07_vic03", "dv08_vic04"],
        )
    )

    anim_lib_pos = text.find('[sub_resource type="AnimationLibrary"')
    assert anim_lib_pos != -1, f"No AnimationLibrary in {tscn_name}"
    text = text[:anim_lib_pos] + anim_block + text[anim_lib_pos:]

    data_marker = "_data = {\n"
    data_pos = text.find(data_marker, anim_lib_pos)
    assert data_pos != -1, f"No _data = {{ in {tscn_name}"
    insert_pos = data_pos + len(data_marker)
    lib_entries = (
        '"death": SubResource("Animation_death"),\n'
        '"victory": SubResource("Animation_victory"),\n'
    )
    text = text[:insert_pos] + lib_entries + text[insert_pos:]

    text = recompute_load_steps(text)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    m = re.search(r"load_steps=(\d+)", text)
    print(f"Updated {tscn_name}: load_steps={m.group(1) if m else '?'}")


def inject_boss() -> None:
    tscn_name = "TheFirstFallen.tscn"
    path = os.path.join(SCENE_DIR, tscn_name)
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    if 'id="Animation_p2_death"' in text and 'id="Animation_p1_victory"' in text and 'id="Animation_p2_victory"' in text:
        print(f"Skipping {tscn_name} (already has p1_victory, p2_death, p2_victory)")
        return

    ext_lines = [
        f'[ext_resource type="Texture2D" path="res://assets/characters/the_first_fallen/{rel}" id="{eid}"]'
        for eid, rel in BOSS_TEXTURES
    ]
    ext_block = "\n".join(ext_lines) + "\n\n"

    first_sub = text.find("[sub_resource")
    assert first_sub != -1, f"No [sub_resource in {tscn_name}"
    text = text[:first_sub] + ext_block + text[first_sub:]

    anim_block = (
        make_texture_anim(
            "Animation_p1_victory",
            "p1_victory",
            0.85,
            [0.0, 0.22, 0.44, 0.66],
            ["dv01_p1vic01", "dv02_p1vic02", "dv03_p1vic03", "dv04_p1vic04"],
        )
        + make_texture_anim(
            "Animation_p2_death",
            "p2_death",
            0.85,
            [0.0, 0.2, 0.42, 0.64],
            ["dv05_p2death01", "dv06_p2death02", "dv07_p2death03", "dv08_p2death04"],
        )
        + make_texture_anim(
            "Animation_p2_victory",
            "p2_victory",
            0.85,
            [0.0, 0.22, 0.44, 0.66],
            ["dv09_p2vic01", "dv10_p2vic02", "dv11_p2vic03", "dv12_p2vic04"],
        )
    )

    anim_lib_pos = text.find('[sub_resource type="AnimationLibrary"')
    assert anim_lib_pos != -1, f"No AnimationLibrary in {tscn_name}"
    text = text[:anim_lib_pos] + anim_block + text[anim_lib_pos:]

    data_marker = "_data = {\n"
    data_pos = text.find(data_marker, anim_lib_pos)
    assert data_pos != -1, f"No _data = {{ in {tscn_name}"
    insert_pos = data_pos + len(data_marker)
    lib_entries = (
        '"p1_victory": SubResource("Animation_p1_victory"),\n'
        '"p2_death": SubResource("Animation_p2_death"),\n'
        '"p2_victory": SubResource("Animation_p2_victory"),\n'
    )
    text = text[:insert_pos] + lib_entries + text[insert_pos:]

    text = recompute_load_steps(text)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    m = re.search(r"load_steps=(\d+)", text)
    print(f"Updated {tscn_name}: load_steps={m.group(1) if m else '?'}")


def main() -> None:
    for tscn_name, char_folder in PLAYABLE_CHARS:
        inject_playable(tscn_name, char_folder)
    inject_boss()
    print("Done! All 9 character scenes updated.")


if __name__ == "__main__":
    main()
