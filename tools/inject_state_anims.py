import os
import re

CHARS = [
    ("Butler.tscn", "butler"),
    ("Kemet.tscn", "kemet"),
    ("Mike.tscn", "mike"),
    ("Muslan.tscn", "muslan"),
    ("OmHami.tscn", "om_hami"),
    ("Rin.tscn", "rin"),
    ("Sunkibo.tscn", "sunkibo"),
]

SCENE_DIR = r"a:\Game\Fallen\src\characters"

NEW_TEXTURES = [
    ("b01", "block/block_01.png"),
    ("b02", "block/block_02.png"),
    ("b03", "block/block_03_impact.png"),
    ("b04", "block/block_04.png"),
    ("d01", "dash/dash_01.png"),
    ("d02", "dash/dash_02.png"),
    ("d03", "dash/dash_03.png"),
    ("d04", "dash/dash_04.png"),
    ("d05", "dash/dash_05.png"),
    ("d06", "dash/dash_06.png"),
    ("a1_01", "combo_air/air1_01_windup.png"),
    ("a1_02", "combo_air/air1_02_jab.png"),
    ("a1_03", "combo_air/air1_03_recover.png"),
    ("a2_01", "combo_air/air2_01_windup.png"),
    ("a2_02", "combo_air/air2_02_hook.png"),
    ("a2_03", "combo_air/air2_03_recover.png"),
    ("a3_01", "combo_air/air3_01_windup.png"),
    ("a3_02", "combo_air/air3_02_slam.png"),
    ("a3_03", "combo_air/air3_03_recover.png"),
]


def inject_scene(tscn_name: str, char_folder: str) -> None:
    path = os.path.join(SCENE_DIR, tscn_name)
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    if 'id="Animation_block"' in text:
        print(f"Skipping {tscn_name} (already has Animation_block)")
        return

    # Build ExtResource lines
    ext_ids = {}
    ext_lines = []
    for idx, (short, rel_path) in enumerate(NEW_TEXTURES, start=1):
        eid = f"9{idx:02d}_{short}"
        ext_ids[short] = eid
        ext_lines.append(
            f'[ext_resource type="Texture2D" path="res://assets/characters/{char_folder}/{rel_path}" id="{eid}"]'
        )
    ext_block = "\n".join(ext_lines) + "\n\n"

    # Insert ExtResources right before first [sub_resource
    first_sub = text.find("[sub_resource")
    assert first_sub != -1, f"No [sub_resource in {tscn_name}"
    text = text[:first_sub] + ext_block + text[first_sub:]

    # Build 6 Animation sub_resources (matching Aron.tscn)
    anim_block = f'''[sub_resource type="Animation" id="Animation_block"]
resource_name = "block"
length = 0.3
loop_mode = 1
step = 0.15
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.15),
"transitions": PackedFloat32Array(1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['b01']}"), ExtResource("{ext_ids['b02']}")]
}}

[sub_resource type="Animation" id="Animation_block_impact"]
resource_name = "block_impact"
length = 0.2
step = 0.1
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.1),
"transitions": PackedFloat32Array(1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['b03']}"), ExtResource("{ext_ids['b04']}")]
}}

[sub_resource type="Animation" id="Animation_dash"]
resource_name = "dash"
length = 0.24
step = 0.04
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.04, 0.08, 0.12, 0.16, 0.2),
"transitions": PackedFloat32Array(1, 1, 1, 1, 1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['d01']}"), ExtResource("{ext_ids['d02']}"), ExtResource("{ext_ids['d03']}"), ExtResource("{ext_ids['d04']}"), ExtResource("{ext_ids['d05']}"), ExtResource("{ext_ids['d06']}")]
}}

[sub_resource type="Animation" id="Animation_air_combo_1"]
resource_name = "air_combo_1"
length = 0.22
step = 0.02
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.06, 0.16),
"transitions": PackedFloat32Array(1, 1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['a1_01']}"), ExtResource("{ext_ids['a1_02']}"), ExtResource("{ext_ids['a1_03']}")]
}}
tracks/1/type = "method"
tracks/1/imported = false
tracks/1/enabled = true
tracks/1/path = NodePath(".")
tracks/1/interp = 1
tracks/1/loop_wrap = true
tracks/1/keys = {{
"times": PackedFloat32Array(0.06, 0.12, 0.16, 0.22),
"transitions": PackedFloat32Array(1, 1, 1, 1),
"values": [{{
"args": [],
"method": &"enable_hitbox"
}}, {{
"args": [],
"method": &"open_air_combo_window"
}}, {{
"args": [],
"method": &"disable_hitbox"
}}, {{
"args": [],
"method": &"finish_air_combo_animation"
}}]
}}

[sub_resource type="Animation" id="Animation_air_combo_2"]
resource_name = "air_combo_2"
length = 0.24
step = 0.02
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.06, 0.18),
"transitions": PackedFloat32Array(1, 1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['a2_01']}"), ExtResource("{ext_ids['a2_02']}"), ExtResource("{ext_ids['a2_03']}")]
}}
tracks/1/type = "method"
tracks/1/imported = false
tracks/1/enabled = true
tracks/1/path = NodePath(".")
tracks/1/interp = 1
tracks/1/loop_wrap = true
tracks/1/keys = {{
"times": PackedFloat32Array(0.06, 0.12, 0.18, 0.24),
"transitions": PackedFloat32Array(1, 1, 1, 1),
"values": [{{
"args": [],
"method": &"enable_hitbox"
}}, {{
"args": [],
"method": &"open_air_combo_window"
}}, {{
"args": [],
"method": &"disable_hitbox"
}}, {{
"args": [],
"method": &"finish_air_combo_animation"
}}]
}}

[sub_resource type="Animation" id="Animation_air_combo_3"]
resource_name = "air_combo_3"
length = 0.36
step = 0.02
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Sprite2D:texture")
tracks/0/interp = 1
tracks/0/loop_wrap = true
tracks/0/keys = {{
"times": PackedFloat32Array(0, 0.1, 0.24),
"transitions": PackedFloat32Array(1, 1, 1),
"update": 1,
"values": [ExtResource("{ext_ids['a3_01']}"), ExtResource("{ext_ids['a3_02']}"), ExtResource("{ext_ids['a3_03']}")]
}}
tracks/1/type = "method"
tracks/1/imported = false
tracks/1/enabled = true
tracks/1/path = NodePath(".")
tracks/1/interp = 1
tracks/1/loop_wrap = true
tracks/1/keys = {{
"times": PackedFloat32Array(0.1, 0.24, 0.36),
"transitions": PackedFloat32Array(1, 1, 1),
"values": [{{
"args": [],
"method": &"enable_hitbox"
}}, {{
"args": [],
"method": &"disable_hitbox"
}}, {{
"args": [],
"method": &"finish_air_combo_animation"
}}]
}}

'''

    anim_lib_pos = text.find('[sub_resource type="AnimationLibrary"')
    assert anim_lib_pos != -1, f"No AnimationLibrary in {tscn_name}"
    text = text[:anim_lib_pos] + anim_block + text[anim_lib_pos:]

    # Inject 6 entries into _data = { ... }
    data_marker = '_data = {\n'
    data_pos = text.find(data_marker, anim_lib_pos)
    assert data_pos != -1, f"No _data = {{ in {tscn_name}"
    insert_pos = data_pos + len(data_marker)
    lib_entries = (
        '"air_combo_1": SubResource("Animation_air_combo_1"),\n'
        '"air_combo_2": SubResource("Animation_air_combo_2"),\n'
        '"air_combo_3": SubResource("Animation_air_combo_3"),\n'
        '"block": SubResource("Animation_block"),\n'
        '"block_impact": SubResource("Animation_block_impact"),\n'
        '"dash": SubResource("Animation_dash"),\n'
    )
    text = text[:insert_pos] + lib_entries + text[insert_pos:]

    # Recompute load_steps = count(ext_resource) + count(sub_resource) + 1
    n_ext = len(re.findall(r'^\[ext_resource ', text, re.MULTILINE))
    n_sub = len(re.findall(r'^\[sub_resource ', text, re.MULTILINE))
    load_steps = n_ext + n_sub + 1
    text = re.sub(r'load_steps=\d+', f'load_steps={load_steps}', text, count=1)

    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Updated {tscn_name}: load_steps={load_steps} ({n_ext} ext, {n_sub} sub)")


def main() -> None:
    for tscn_name, char_folder in CHARS:
        inject_scene(tscn_name, char_folder)


if __name__ == "__main__":
    main()
