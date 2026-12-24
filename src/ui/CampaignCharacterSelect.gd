class_name CampaignCharacterSelect
extends Control

## Dedicated Single Player Character Select for Campaign Mode
## Supports Keyboard (WASD / IJKL), Gamepad (D-Pad / Left Stick), and Mouse control
## with live animated Neo-Geo idle preview and strict single-player device isolation.

const CharacterPreviewSpriteScript = preload("res://src/ui/CharacterPreviewSprite.gd")
const SettingsManagerScript = preload("res://src/core/SettingsManager.gd")
const METAL_FONT = preload("res://assets/fonts/MetalMania-Regular.ttf")

const STICK_ENGAGE_THRESHOLD: float = 0.58
const STICK_RELEASE_THRESHOLD: float = 0.32
const STICK_STEP_COOLDOWN_MSEC: int = 135

const CHARACTERS = [
	{
		"id": "aron",
		"name": "ARON",
		"title": "Speed Brawler",
		"archetype": "✦ SPEED BRAWLER / COMBO RUSHDOWN ✦",
		"lore": "A relentless street brawler who channels electric agility into lightning-quick boxing combos. He sets out into the shattered world to uncover the origin of the Cataclysm.",
		"portrait": "res://assets/ui/portraits/portrait_aron.png",
		"preview": "res://assets/characters/aron/idle/idle_01.png",
		"color": Color(0.2, 0.85, 1.0),
		"speed": "★★★★★",
		"power": "★★★☆☆",
		"range": "★★☆☆☆",
		"tech": "★★★☆☆",
		"locked": false
	},
	{
		"id": "om_hami",
		"name": "OM HAMI",
		"title": "Cane Martial Zoner",
		"archetype": "✦ SPACING ZONER / STAFF MASTER ✦",
		"lore": "A disciplined martial elder wielding an ancestral walking cane. Using calculated reach, sweeps, and deflective strikes, he controls space and punishes reckless foes.",
		"portrait": "res://assets/ui/portraits/portrait_om_hami.png",
		"preview": "res://assets/characters/om_hami/idle/idle_01.png",
		"color": Color(1.0, 0.78, 0.25),
		"speed": "★★☆☆☆",
		"power": "★★★☆☆",
		"range": "★★★★★",
		"tech": "★★★★☆",
		"locked": false
	},
	{
		"id": "kemet",
		"name": "KEMET",
		"title": "Claw Assassin",
		"archetype": "✦ AERIAL HUNTER / CLAW ASSASSIN ✦",
		"lore": "A lethal shadow assassin fighting with twin jagged claw gauntlets. Excels at high-speed lunges, vertical repositioning, and ferocious air-to-ground pursuit.",
		"portrait": "res://assets/ui/portraits/portrait_kemet.png",
		"preview": "res://assets/characters/kemet/idle/idle_01.png",
		"color": Color(0.95, 0.35, 0.25),
		"speed": "★★★★☆",
		"power": "★★★★☆",
		"range": "★★★☆☆",
		"tech": "★★★★☆",
		"locked": false
	},
	{
		"id": "butler",
		"name": "BUTLER",
		"title": "Cloth Flame Vanguard",
		"archetype": "✦ PHANTOM PYRO / TACTICAL VANGUARD ✦",
		"lore": "An impeccably dressed servant commanding phantom blue flames. Combines elegant movement with mid-range fire blasts and refined defensive parries.",
		"portrait": "res://assets/ui/portraits/portrait_butler.png",
		"preview": "res://assets/characters/butler/idle/idle_01.png",
		"color": Color(1.0, 0.82, 0.35),
		"speed": "★★★☆☆",
		"power": "★★★★☆",
		"range": "★★★★☆",
		"tech": "★★★☆☆",
		"locked": false
	},
	{
		"id": "mike",
		"name": "MIKE",
		"title": "College Chair Vanguard",
		"archetype": "✦ ARMORED BRAWLER / HEAVY GRAPPLER ✦",
		"lore": "An eccentric collegiate powerhouse wielding an indestructible steel folding chair. Delivers overwhelming armor, devastating overhead smashes, and massive knockback.",
		"portrait": "res://assets/ui/portraits/portrait_mike.png",
		"preview": "res://assets/characters/mike/idle/idle_01.png",
		"color": Color(0.95, 0.65, 0.25),
		"speed": "★★☆☆☆",
		"power": "★★★★★",
		"range": "★★★☆☆",
		"tech": "★★☆☆☆",
		"locked": false
	},
	{
		"id": "muslan",
		"name": "MUSLAN",
		"title": "The Southern Troubadour",
		"archetype": "✦ GUITAR WEAPONEER / SONIC TROUBADOUR ✦",
		"lore": "A wandering urban minstrel wielding a heavy hard guitar case as a devastating melee weapon. Blends fluid acrobatic movement with heavy blunt impact strikes.",
		"portrait": "res://assets/ui/portraits/portrait_muslan.png",
		"preview": "res://assets/characters/muslan/idle/idle_01.png",
		"color": Color(0.35, 0.7, 0.95),
		"speed": "★★★☆☆",
		"power": "★★★☆☆",
		"range": "★★★★☆",
		"tech": "★★★★☆",
		"locked": false
	},
	{
		"id": "rin",
		"name": "RIN",
		"title": "The Mystic Weaver",
		"archetype": "✦ CELESTIAL WEAVER / ASTRAL HOVER ✦",
		"lore": "A mystical guardian who hovers freely in mid-air, manipulating incandescent energy ribbons into piercing whips, spiraling drills, and cosmic shockwaves.",
		"portrait": "res://assets/ui/portraits/portrait_rin.png",
		"preview": "res://assets/characters/rin/idle/idle_01.png",
		"color": Color(0.95, 0.4, 0.65),
		"speed": "★★★★☆",
		"power": "★★★☆☆",
		"range": "★★★★☆",
		"tech": "★★★★★",
		"locked": false
	},
	{
		"id": "sunkibo",
		"name": "SUNKIBO",
		"title": "The Ignored Scion",
		"archetype": "✦ CELESTIAL MONKEY KING / RUYI SAGE ✦",
		"lore": "A prodigy martial artist wielding the sacred red-and-gold Ruyi staff. Agile, acrobatic, and relentless, he channels the spirit of the Great Sage with devastating celestial earthshaker strikes.",
		"portrait": "res://assets/ui/portraits/portrait_sunkibo.png",
		"preview": "res://assets/characters/sunkibo/idle/idle_01.png",
		"color": Color(0.9, 0.6, 0.2),
		"speed": "★★★★★",
		"power": "★★★★☆",
		"range": "★★★★☆",
		"tech": "★★★★★",
		"locked": false
	}
]

var selected_index: int = 0
var transition_started: bool = false
var button_nodes: Array[Button] = []
var current_device_type: String = "keyboard_wasd"
var current_device_id: int = -1
var _awaiting_control_bind: bool = true
var _gate_backdrop: ColorRect = null
var _gate_title_lbl: Label = null
var _gate_sub_lbl: Label = null
var _gate_hint_lbl: Label = null
var _gate_back_btn: Button = null

var _idle_preview: Control = null
var _preview_tween: Tween = null
var _button_tweens: Dictionary = {}
var _base_btn_normal_style: StyleBoxFlat = null
var _base_btn_focus_style: StyleBoxFlat = null
var _stick_latched: Vector2i = Vector2i.ZERO
var _last_stick_step_msec: int = 0

# Node References
@onready var showcase_panel: PanelContainer = $MainHBox/LeftShowcase
@onready var portrait_frame: PanelContainer = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/PortraitFrame
@onready var portrait_texture: TextureRect = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/PortraitFrame/PortraitTexture
@onready var archetype_label: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/ArchetypeBadge
@onready var hero_name_label: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/HeroName
@onready var hero_title_label: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/HeroTitle
@onready var lore_label: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/LoreLabel
@onready var stat_speed: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/StatsGrid/ValSpeed
@onready var stat_power: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/StatsGrid/ValPower
@onready var stat_range: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/StatsGrid/ValRange
@onready var stat_tech: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/StatsGrid/ValTech
@onready var lock_badge: Label = $MainHBox/LeftShowcase/MarginContainer/VBoxContainer/LockBadge

@onready var grid_container: GridContainer = $MainHBox/RightRoster/GridCenter/GridContainer
@onready var btn_back: Button = $BottomBar/BtnBack
@onready var btn_start: Button = $BottomBar/BtnStart
@onready var status_hint: Label = $BottomBar/StatusHint
@onready var fade_overlay: ColorRect = get_node_or_null("FadeOverlay")

var warning_tween: Tween

func _ready() -> void:
	GameManager.game_mode = "campaign"
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_bgm("main_menu", 0.4)

	if not Input.joy_connection_changed.is_connected(_on_campaign_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_campaign_joy_connection_changed)

	if fade_overlay:
		fade_overlay.color = Color(0, 0, 0, 1)
		var enter_tw = create_tween()
		enter_tw.tween_property(fade_overlay, "color:a", 0.0, 0.25)

	_apply_header_frame_spacing()
	_ensure_showcase_idle_preview()

	# Keep footer buttons mouse-clickable while locking directional focus inside the 4x2 roster grid
	btn_back.focus_mode = Control.FOCUS_NONE
	btn_start.focus_mode = Control.FOCUS_NONE

	btn_back.pressed.connect(_on_back_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	if am:
		am.suppress_select_for(120)
		am.wire_button_sfx(btn_back, "", true)
		am.wire_button_sfx(btn_start, "", true)

	_setup_roster_buttons()
	_wire_roster_focus_neighbors()
	_build_control_gate_overlay()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and not lm.locale_changed.is_connected(_on_campaign_locale_changed):
		lm.locale_changed.connect(_on_campaign_locale_changed)
	_update_locale_ui()

	_select_character(0)
	_open_control_gate()

func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_campaign_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_campaign_joy_connection_changed)
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed") and lm.locale_changed.is_connected(_on_campaign_locale_changed):
		lm.locale_changed.disconnect(_on_campaign_locale_changed)

func _on_campaign_locale_changed(_locale: String) -> void:
	_update_locale_ui()

func _on_campaign_joy_connection_changed(device: int, connected: bool) -> void:
	if transition_started or _awaiting_control_bind:
		return
	if not connected and current_device_type == "joypad" and device == current_device_id:
		_open_control_gate()
		if _gate_hint_lbl:
			_gate_hint_lbl.text = (
				"Controller terputus! Sambungkan kembali atau pilih skema kendali di atas."
				if _is_indonesian()
				else "Controller disconnected! Reconnect it or choose a control preset above."
			)
			_gate_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))

func _apply_header_frame_spacing() -> void:
	var hdr_title := get_node_or_null("HeaderTitle") as Label
	var hdr_sub := get_node_or_null("HeaderSubtitle") as Label
	if hdr_title:
		hdr_title.offset_top = 33.0
		hdr_title.offset_bottom = 73.0
		hdr_title.add_theme_font_size_override("font_size", 30)
	if hdr_sub:
		hdr_sub.offset_top = 86.0
		hdr_sub.offset_bottom = 108.0

func _ensure_showcase_idle_preview() -> void:
	if _idle_preview and is_instance_valid(_idle_preview):
		return
	if not portrait_texture:
		return
	portrait_texture.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
	_idle_preview = CharacterPreviewSpriteScript.new()
	_idle_preview.name = "ShowcaseIdlePreview"
	_idle_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_texture.add_child(_idle_preview)

func _setup_roster_buttons() -> void:
	button_nodes.clear()
	_button_tweens.clear()
	var children = grid_container.get_children()

	for i in range(children.size()):
		var btn = children[i] as Button
		if btn:
			var char_idx = i
			button_nodes.append(btn)

			if i == 0:
				var st_norm := btn.get_theme_stylebox("normal")
				if st_norm is StyleBoxFlat:
					_base_btn_normal_style = (st_norm as StyleBoxFlat).duplicate() as StyleBoxFlat
				var st_foc := btn.get_theme_stylebox("focus")
				if st_foc is StyleBoxFlat:
					_base_btn_focus_style = (st_foc as StyleBoxFlat).duplicate() as StyleBoxFlat

			btn.resized.connect(func(): btn.pivot_offset = btn.size / 2.0)
			btn.pivot_offset = btn.size / 2.0

			if char_idx < CHARACTERS.size():
				var is_locked = CHARACTERS[char_idx].get("locked", false)
				var tex = btn.get_node_or_null("Texture")
				var lock_icon = btn.get_node_or_null("LockIcon")
				if lock_icon:
					lock_icon.visible = is_locked
				if tex:
					tex.modulate = Color(0.4, 0.4, 0.45, 0.8) if is_locked else Color.WHITE

			btn.pressed.connect(func(): _on_button_clicked(char_idx))
			btn.focus_entered.connect(func(): _on_button_focused(char_idx))
			btn.focus_exited.connect(func(): _animate_button(btn, false))
			btn.mouse_entered.connect(func():
				if not transition_started and not _awaiting_control_bind:
					btn.grab_focus()
			)

func _wire_roster_focus_neighbors() -> void:
	var count := button_nodes.size()
	if count < 8:
		return
	for i in range(count):
		var btn := button_nodes[i]
		var left_idx := (i + 3) if (i % 4 == 0) else (i - 1)
		var right_idx := (i - 3) if (i % 4 == 3) else (i + 1)
		var up_idx := (i - 4) if i >= 4 else (i + 4)
		var down_idx := (i + 4) if i < 4 else (i - 4)
		btn.focus_neighbor_left = button_nodes[left_idx].get_path()
		btn.focus_neighbor_right = button_nodes[right_idx].get_path()
		btn.focus_neighbor_top = button_nodes[up_idx].get_path()
		btn.focus_neighbor_bottom = button_nodes[down_idx].get_path()

func _restore_roster_focus_if_lost() -> bool:
	if get_viewport().gui_get_focus_owner() != null:
		return false
	if selected_index >= 0 and selected_index < button_nodes.size():
		button_nodes[selected_index].grab_focus()
		return true
	return false

func _on_button_focused(idx: int) -> void:
	if idx != selected_index:
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("select")
		_select_character(idx)
	_animate_button(button_nodes[idx], true)

func _on_button_clicked(idx: int) -> void:
	_select_character(idx)
	var data = CHARACTERS[idx]
	if data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("error")
		_show_warning("Karakter %s masih terkunci!" % data["name"])
	else:
		_confirm_and_start()

func _update_locale_ui() -> void:
	_apply_header_frame_spacing()
	var header_lbl := get_node_or_null("HeaderTitle") as Label
	if header_lbl:
		header_lbl.text = "CAMPAIGN MODE"
	var sub_lbl := get_node_or_null("HeaderSubtitle") as Label
	if sub_lbl:
		sub_lbl.text = "PILIH PETARUNG UNTUK MEMULAI PERJALANAN" if _is_indonesian() else "SELECT YOUR HERO TO EMBARK"
	var roster_hdr := get_node_or_null("MainHBox/RightRoster/RosterHeader") as Label
	if roster_hdr:
		roster_hdr.text = "PETARUNG PILIHAN" if _is_indonesian() else "ROSTER OF WARRIORS"
	if btn_back:
		btn_back.text = "◀ " + tr("UI_BACK") + " [ESC]"
	_refresh_control_gate_texts()
	_update_device_status_prompts()
	_select_character(selected_index)

func _select_character(idx: int) -> void:
	var prev_idx := selected_index
	selected_index = clampi(idx, 0, CHARACTERS.size() - 1)
	var data: Dictionary = CHARACTERS[selected_index]
	var char_id: String = str(data["id"])
	var accent: Color = data.get("color", Color(0.2, 0.85, 1.0))
	var lm := get_node_or_null("/root/LocalizationManager")

	_ensure_showcase_idle_preview()

	# Update UI Showcase kiri dengan warna identitas asli (tanpa perkalian modulate Cyan)
	hero_name_label.text = str(data["name"])
	hero_name_label.modulate = Color.WHITE
	hero_name_label.add_theme_color_override("font_color", accent)

	hero_title_label.text = lm.get_character_title(char_id) if lm else str(data["title"])
	archetype_label.text = str(data["archetype"])
	archetype_label.modulate = Color.WHITE
	archetype_label.add_theme_color_override("font_color", accent)

	lore_label.text = lm.get_character_bio(char_id) if lm else str(data["lore"])

	stat_speed.text = str(data.get("speed", "★★★☆☆"))
	stat_power.text = str(data.get("power", "★★★☆☆"))
	stat_range.text = str(data.get("range", "★★★☆☆"))
	stat_tech.text = str(data.get("tech", "★★★☆☆"))

	if ResourceLoader.exists(data["portrait"]):
		portrait_texture.texture = load(data["portrait"])
	elif ResourceLoader.exists(data["preview"]):
		portrait_texture.texture = load(data["preview"])

	var is_locked: bool = data.get("locked", false)
	if _idle_preview:
		var prev_char_id: String = str(_idle_preview.get("character_id"))
		_idle_preview.set_character(char_id, accent, false)
		_idle_preview.set_sprite_tint(Color(0.4, 0.4, 0.45, 0.8) if is_locked else Color.WHITE)
		if prev_char_id != "" and prev_char_id != char_id and prev_idx != selected_index:
			if _preview_tween and _preview_tween.is_valid():
				_preview_tween.kill()
			portrait_texture.pivot_offset = portrait_texture.size * 0.5
			portrait_texture.scale = Vector2(0.93, 0.93)
			portrait_texture.modulate = Color(1.0, 1.0, 1.0, 0.82)
			_preview_tween = create_tween().set_parallel(true)
			_preview_tween.tween_property(portrait_texture, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_preview_tween.tween_property(portrait_texture, "modulate:a", 1.0, 0.16)

	if is_locked:
		lock_badge.visible = true
		btn_start.disabled = true
		btn_start.text = tr("CS_LOCKED")
		btn_start.modulate = Color(0.6, 0.6, 0.6)
	else:
		lock_badge.visible = false
		btn_start.disabled = false
		btn_start.text = tr("CS_START_CAMPAIGN") + " ▶ [%s]" % _get_confirm_key_badge()
		btn_start.modulate = Color(1.0, 0.85, 0.35)

	_update_portrait_border(accent, is_locked)
	_refresh_roster_button_styles(selected_index, accent)

func _refresh_roster_button_styles(active_idx: int, accent: Color) -> void:
	for i in range(button_nodes.size()):
		var b := button_nodes[i]
		var is_sel := (i == active_idx)
		b.modulate = Color(1.08, 1.08, 1.08, 1.0) if is_sel else Color(0.84, 0.84, 0.88, 1.0)
		if _base_btn_focus_style and _base_btn_normal_style:
			if is_sel:
				var active_sb := _base_btn_focus_style.duplicate() as StyleBoxFlat
				active_sb.border_color = accent.lightened(0.18)
				active_sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
				active_sb.shadow_size = 9
				active_sb.bg_color = Color(
					lerpf(0.08, accent.r, 0.16),
					lerpf(0.10, accent.g, 0.16),
					lerpf(0.16, accent.b, 0.16),
					0.96
				)
				b.add_theme_stylebox_override("normal", active_sb)
				b.add_theme_stylebox_override("focus", active_sb)
				b.add_theme_stylebox_override("hover", active_sb)
			else:
				var idle_hover := _base_btn_normal_style.duplicate() as StyleBoxFlat
				idle_hover.border_color = Color(0.58, 0.52, 0.34, 0.78)
				b.add_theme_stylebox_override("normal", _base_btn_normal_style)
				b.add_theme_stylebox_override("focus", _base_btn_focus_style)
				b.add_theme_stylebox_override("hover", idle_hover)
		if not is_sel and not b.has_focus():
			_animate_button(b, false)

func _update_portrait_border(accent_color: Color, is_locked: bool) -> void:
	var sb = portrait_frame.get_theme_stylebox("panel")
	if sb and sb is StyleBoxFlat:
		var new_sb = sb.duplicate() as StyleBoxFlat
		if is_locked:
			new_sb.border_color = Color(0.5, 0.3, 0.3, 0.6)
			new_sb.shadow_color = Color(0.3, 0.1, 0.1, 0.4)
		else:
			new_sb.border_color = accent_color
			new_sb.shadow_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.5)
			new_sb.shadow_size = 10
		portrait_frame.add_theme_stylebox_override("panel", new_sb)

func _animate_button(btn: Button, is_active: bool) -> void:
	if not is_instance_valid(btn):
		return
	var id_key := btn.get_instance_id()
	if _button_tweens.has(id_key):
		var prev_tw: Tween = _button_tweens[id_key]
		if prev_tw and prev_tw.is_valid():
			prev_tw.kill()
	var target_scale := Vector2(1.06, 1.06) if is_active else Vector2.ONE
	if btn.scale.is_equal_approx(target_scale):
		return
	var tween := create_tween()
	_button_tweens[id_key] = tween
	tween.tween_property(btn, "scale", target_scale, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func _extract_keycode(ev: InputEventKey) -> Key:
	return ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode

func _step_focus_direction(step_dir: Vector2i) -> void:
	if step_dir == Vector2i.ZERO:
		return
	var owner_ctrl := get_viewport().gui_get_focus_owner()
	if owner_ctrl == null:
		_restore_page_or_roster_focus()
		return
	var neighbor_path: NodePath = NodePath()
	if step_dir.x < 0:
		neighbor_path = owner_ctrl.focus_neighbor_left
	elif step_dir.x > 0:
		neighbor_path = owner_ctrl.focus_neighbor_right
	elif step_dir.y < 0:
		neighbor_path = owner_ctrl.focus_neighbor_top
	elif step_dir.y > 0:
		neighbor_path = owner_ctrl.focus_neighbor_bottom
	if not neighbor_path.is_empty():
		var target := owner_ctrl.get_node_or_null(neighbor_path) as Control
		if target and target.is_visible_in_tree() and target.focus_mode != Control.FOCUS_NONE:
			target.grab_focus()

func _restore_page_or_roster_focus() -> bool:
	return _restore_roster_focus_if_lost()

func _filter_joypad_motion_hysteresis(motion: InputEventJoypadMotion) -> bool:
	# Handles Left Stick UI navigation directly via Schmitt-trigger hysteresis (0.58 engage / 0.32 release)
	# so smooth analog thumb ramps (0.0 -> 0.52 -> 0.75) always step once and deadzone jitter never double-fires.
	if motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y:
		return false
	var val := motion.axis_value
	var now_msec := Time.get_ticks_msec()
	if motion.axis == JOY_AXIS_LEFT_X:
		var prev := _stick_latched.x
		if prev != 0:
			if (prev < 0 and val > -STICK_RELEASE_THRESHOLD) or (prev > 0 and val < STICK_RELEASE_THRESHOLD):
				_stick_latched.x = 0
			else:
				return true
		if absf(val) >= STICK_ENGAGE_THRESHOLD and (now_msec - _last_stick_step_msec >= STICK_STEP_COOLDOWN_MSEC):
			var dir_x := -1 if val < 0.0 else 1
			_stick_latched.x = dir_x
			_last_stick_step_msec = now_msec
			_step_focus_direction(Vector2i(dir_x, 0))
		return true
	else:
		var prev_y := _stick_latched.y
		if prev_y != 0:
			if (prev_y < 0 and val > -STICK_RELEASE_THRESHOLD) or (prev_y > 0 and val < STICK_RELEASE_THRESHOLD):
				_stick_latched.y = 0
			else:
				return true
		if absf(val) >= STICK_ENGAGE_THRESHOLD and (now_msec - _last_stick_step_msec >= STICK_STEP_COOLDOWN_MSEC):
			var dir_y := -1 if val < 0.0 else 1
			_stick_latched.y = dir_y
			_last_stick_step_msec = now_msec
			_step_focus_direction(Vector2i(0, dir_y))
		return true

func _get_profile_keys(profile: String, fallback: Array, include_dodge: bool = true) -> Array:
	var sm := get_node_or_null("/root/SettingsManager")
	if not sm:
		return fallback
	var bindings: Dictionary = sm.get_keyboard_profile_map(profile)
	if not include_dodge:
		bindings.erase("dodge")
	return bindings.values()

func _get_profile_attack_key(profile: String, fallback: int) -> int:
	var sm := get_node_or_null("/root/SettingsManager")
	return int(sm.get_keyboard_binding(profile, "attack")) if sm else fallback

func _input(event: InputEvent) -> void:
	if transition_started:
		if not (event is InputEventMouseMotion):
			get_viewport().set_input_as_handled()
		return

	# Phase 1: Gate "Press Your Control to Start" before unlocking character selection
	if _awaiting_control_bind:
		if event is InputEventMouseMotion:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var k := _extract_keycode(event as InputEventKey)
			if k == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_on_back_pressed()
				return
			if k in _get_profile_keys("keyboard_wasd", [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F, KEY_SHIFT]):
				get_viewport().set_input_as_handled()
				_lock_campaign_control("keyboard_wasd", -1)
				return
			if k in _get_profile_keys("keyboard_arrows", [KEY_I, KEY_J, KEY_K, KEY_L, KEY_H, KEY_U]):
				get_viewport().set_input_as_handled()
				_lock_campaign_control("keyboard_arrows", -1)
				return
			get_viewport().set_input_as_handled()
			_flash_gate_preset_reminder()
			return

		if event is InputEventJoypadButton and event.pressed:
			get_viewport().set_input_as_handled()
			if event.button_index == JOY_BUTTON_B:
				_on_back_pressed()
				return
			if event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				_lock_campaign_control("joypad", event.device)
			else:
				_flash_gate_preset_reminder()
			return

		if event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_ENGAGE_THRESHOLD and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			get_viewport().set_input_as_handled()
			var mot := event as InputEventJoypadMotion
			_stick_latched = Vector2i(
				(-1 if mot.axis_value < 0.0 else 1) if mot.axis == JOY_AXIS_LEFT_X else 0,
				(-1 if mot.axis_value < 0.0 else 1) if mot.axis == JOY_AXIS_LEFT_Y else 0
			)
			_last_stick_step_msec = Time.get_ticks_msec()
			_lock_campaign_control("joypad", event.device)
			return

		if event is InputEventMouseButton and event.pressed:
			# Allow GUI click on preset cards or Gate Back button; otherwise flash reminder
			var mouse_pos := (event as InputEventMouseButton).global_position
			if _gate_back_btn and _gate_back_btn.get_global_rect().has_point(mouse_pos):
				return
			for badge_node in get_tree().get_nodes_in_group("campaign_preset_badges"):
				if badge_node is Control and (badge_node as Control).get_global_rect().has_point(mouse_pos):
					return
			get_viewport().set_input_as_handled()
			_flash_gate_preset_reminder()
			return
		return

	# Phase 2: Enforce ONLY the locked control device (plus Esc & Mouse) during Campaign Character Select
	if event is InputEventKey and event.pressed:
		var k := _extract_keycode(event as InputEventKey)
		if k == KEY_ESCAPE:
			return
		if current_device_type == "keyboard_wasd":
			if not (k in _get_profile_keys("keyboard_wasd", [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F], false)):
				get_viewport().set_input_as_handled()
				return
		elif current_device_type == "keyboard_arrows":
			if not (k in _get_profile_keys("keyboard_arrows", [KEY_I, KEY_J, KEY_K, KEY_L, KEY_H], false)):
				get_viewport().set_input_as_handled()
				return
		elif current_device_type == "joypad":
			get_viewport().set_input_as_handled()
			return

	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if current_device_type != "joypad" or event.device != current_device_id:
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadMotion:
			if _filter_joypad_motion_hysteresis(event as InputEventJoypadMotion):
				get_viewport().set_input_as_handled()
				return

	# Restore focus cleanly if focus was cleared before directional navigation
	if (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		if _restore_roster_focus_if_lost():
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if transition_started or _awaiting_control_bind:
		return

	# ESC / Bound Controller Circle (B): Kembali ke Menu Utama
	if event is InputEventKey and event.pressed and not event.echo and _extract_keycode(event as InputEventKey) == KEY_ESCAPE:
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return
	if current_device_type == "joypad" and event is InputEventJoypadButton and event.pressed and event.device == current_device_id and event.button_index == JOY_BUTTON_B:
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return

	# Konfirmasi sesuai perangkat yang dikunci (fallback apabila fokus sedang kosong atau tombol START ditekan)
	var p1_atk_k := _get_profile_attack_key("keyboard_wasd", KEY_F)
	var p2_atk_k := _get_profile_attack_key("keyboard_arrows", KEY_H)
	if current_device_type == "keyboard_wasd" and event is InputEventKey and event.pressed and not event.echo and _extract_keycode(event as InputEventKey) == p1_atk_k:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
		return
	elif current_device_type == "keyboard_arrows" and event is InputEventKey and event.pressed and not event.echo and _extract_keycode(event as InputEventKey) == p2_atk_k:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
		return
	elif current_device_type == "joypad" and event is InputEventJoypadButton and event.pressed and event.device == current_device_id and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
		return

func _on_back_pressed() -> void:
	if transition_started:
		return
	transition_started = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	if fade_overlay:
		var fade_tw = create_tween()
		fade_tw.tween_property(fade_overlay, "color:a", 1.0, 0.2)
		await fade_tw.finished
	GameManager.go_to_main_menu()

func _on_start_pressed() -> void:
	var data = CHARACTERS[selected_index]
	if data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("error")
		_show_warning("Karakter %s masih terkunci!" % data["name"])
		return

	_confirm_and_start()

func _confirm_and_start() -> void:
	if transition_started:
		return
	transition_started = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")

	var data = CHARACTERS[selected_index]
	status_hint.text = "ENTERING THE FALLEN AS %s..." % data["name"]
	status_hint.modulate = Color(0.2, 1.0, 0.4)

	portrait_frame.pivot_offset = portrait_frame.size * 0.5
	btn_start.pivot_offset = btn_start.size * 0.5
	var tween = create_tween().set_parallel(true)
	tween.tween_property(portrait_frame, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_BACK)
	tween.tween_property(btn_start, "scale", Vector2(1.06, 1.06), 0.18)

	await get_tree().create_timer(0.35).timeout
	if fade_overlay:
		var fade_tw = create_tween()
		fade_tw.tween_property(fade_overlay, "color:a", 1.0, 0.25)
		await fade_tw.finished

	GameManager.start_campaign(data["id"], current_device_type, current_device_id)

func _show_warning(msg: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	if warning_tween and warning_tween.is_valid():
		warning_tween.kill()

	status_hint.text = msg
	status_hint.modulate = Color(1.0, 0.3, 0.3)

	warning_tween = create_tween()
	warning_tween.tween_property(status_hint, "scale", Vector2(1.1, 1.1), 0.1)
	warning_tween.tween_property(status_hint, "scale", Vector2.ONE, 0.1)
	warning_tween.tween_interval(1.5)
	warning_tween.tween_callback(func():
		_update_device_status_prompts()
	)


# ==============================================================================
# STORY MODE CONTROL BINDING GATE ("PRESS YOUR CONTROL TO START")
# ==============================================================================

func _is_indonesian() -> bool:
	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_method("get_locale"):
		return String(lm.call("get_locale")) == "id"
	return false

func _get_confirm_key_badge() -> String:
	if current_device_type == "joypad":
		return "A / CROSS"
	return GameManager.ensure_settings_manager().key_label(current_device_type, "attack")

func _preset_text(profile: String) -> String:
	var sm := GameManager.ensure_settings_manager()
	return "%s + [%s]" % [sm.direction_label(profile), sm.key_label(profile, "attack")]

func _update_device_status_prompts() -> void:
	if not status_hint:
		return
	var is_id := _is_indonesian()
	match current_device_type:
		"joypad":
			var pad_label := "PAD %d" % (current_device_id + 1)
			status_hint.text = (
				"%s: [D-PAD / LS] Pilih Hero  •  [A / Cross] Mulai Story  •  [B / Circle] Kembali" % pad_label
				if is_id
				else "%s: [D-PAD / LS] Select Hero  •  [A / Cross] Start Story  •  [B / Circle] Back" % pad_label
			)
		_:
			var directions: String = GameManager.ensure_settings_manager().direction_label(current_device_type)
			status_hint.text = ("[%s] Pilih Hero  •  [%s] Mulai Story  •  [ESC] Kembali" if is_id else "[%s] Select Hero  •  [%s] Start Story  •  [ESC] Back") % [directions, _get_confirm_key_badge()]
	status_hint.modulate = Color(0.75, 0.82, 0.92)
	if btn_back:
		var back_key := "[B / ESC]" if current_device_type == "joypad" else "[ESC]"
		btn_back.text = "◀ %s %s" % [tr("UI_BACK"), back_key]

func _build_control_gate_overlay() -> void:
	_gate_backdrop = ColorRect.new()
	_gate_backdrop.name = "ControlBindGate"
	_gate_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gate_backdrop.color = Color(0.02, 0.03, 0.07, 0.88)
	_gate_backdrop.z_index = 60
	add_child(_gate_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gate_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(660.0, 340.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.09, 0.97)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.95, 0.78, 0.28, 0.95)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.75)
	sb.shadow_size = 16
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	_gate_title_lbl = Label.new()
	_gate_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_title_lbl.add_theme_font_override("font", METAL_FONT)
	_gate_title_lbl.add_theme_font_size_override("font_size", 34)
	_gate_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.30))
	vbox.add_child(_gate_title_lbl)

	_gate_sub_lbl = Label.new()
	_gate_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_sub_lbl.add_theme_font_size_override("font_size", 15)
	_gate_sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	vbox.add_child(_gate_sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	vbox.add_child(cards_row)

	cards_row.add_child(_create_preset_badge("KEYBOARD 1", _preset_text("keyboard_wasd"), Color(0.20, 0.85, 1.0), "keyboard_wasd"))
	cards_row.add_child(_create_preset_badge("KEYBOARD 2", _preset_text("keyboard_arrows"), Color(1.0, 0.65, 0.25), "keyboard_arrows"))
	cards_row.add_child(_create_preset_badge("CONTROLLER", "D-PAD / LS + [A]", Color(0.40, 0.92, 0.55), "joypad"))

	_gate_hint_lbl = Label.new()
	_gate_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_hint_lbl.add_theme_font_size_override("font_size", 14)
	_gate_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	vbox.add_child(_gate_hint_lbl)

	var back_row := CenterContainer.new()
	vbox.add_child(back_row)

	_gate_back_btn = Button.new()
	_gate_back_btn.name = "BtnGateBack"
	_gate_back_btn.focus_mode = Control.FOCUS_NONE
	_gate_back_btn.custom_minimum_size = Vector2(170.0, 34.0)
	_gate_back_btn.add_theme_font_override("font", METAL_FONT)
	_gate_back_btn.add_theme_font_size_override("font_size", 15)
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.14, 0.08, 0.11, 0.95)
	bst.set_border_width_all(1)
	bst.border_color = Color(0.68, 0.30, 0.34, 0.9)
	bst.set_corner_radius_all(6)
	var bhover := bst.duplicate() as StyleBoxFlat
	bhover.bg_color = Color(0.24, 0.11, 0.15, 0.98)
	bhover.border_color = Color(1.0, 0.78, 0.35, 1.0)
	_gate_back_btn.add_theme_stylebox_override("normal", bst)
	_gate_back_btn.add_theme_stylebox_override("hover", bhover)
	_gate_back_btn.add_theme_stylebox_override("pressed", bhover)
	_gate_back_btn.pressed.connect(_on_back_pressed)
	back_row.add_child(_gate_back_btn)

func _create_preset_badge(hdr_text: String, keys_text: String, accent: Color, preset_type: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(188.0, 82.0)
	box.add_to_group("campaign_preset_badges")
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.16, 0.95)
	st.set_border_width_all(2)
	st.border_color = accent
	st.set_corner_radius_all(8)
	box.add_theme_stylebox_override("panel", st)

	if preset_type in ["keyboard_wasd", "keyboard_arrows"]:
		box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		box.gui_input.connect(func(ev: InputEvent):
			if _awaiting_control_bind and not transition_started and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				_lock_campaign_control(preset_type, -1)
		)
	elif preset_type == "joypad":
		box.gui_input.connect(func(ev: InputEvent):
			if _awaiting_control_bind and not transition_started and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				var pads := Input.get_connected_joypads()
				if not pads.is_empty():
					_lock_campaign_control("joypad", int(pads[0]))
				else:
					_flash_gate_preset_reminder()
		)

	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	box.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var l1 := Label.new()
	l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l1.text = hdr_text
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 12)
	l1.add_theme_color_override("font_color", accent)
	vb.add_child(l1)

	var l2 := Label.new()
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l2.text = keys_text
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 17)
	l2.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(l2)
	return box

func _refresh_control_gate_texts() -> void:
	if not _gate_backdrop:
		return
	var is_id := _is_indonesian()
	if _gate_title_lbl:
		_gate_title_lbl.text = "PILIH KENDALI STORY MODE" if is_id else "CHOOSE STORY MODE CONTROLS"
	if _gate_sub_lbl:
		_gate_sub_lbl.text = (
			"Tekan tombol dari skema kendali yang ingin kamu gunakan dari awal cerita hingga tamat:"
			if is_id
			else "Press a button on the control preset you want to use from start to finish:"
		)
	if _gate_hint_lbl:
		_gate_hint_lbl.text = (
			"Tekan tombol sesuai pilihan di atas untuk memulai  •  [ESC / B] Kembali"
			if is_id
			else "Use one of the controls above to begin  •  [ESC / B] Back"
		)
		_gate_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	if _gate_back_btn:
		_gate_back_btn.text = "◀ %s [ESC / B]" % tr("UI_BACK")

func _open_control_gate() -> void:
	_awaiting_control_bind = true
	get_viewport().gui_release_focus()
	_refresh_control_gate_texts()
	if _gate_backdrop:
		_gate_backdrop.visible = true

func _lock_campaign_control(dev_type: String, dev_id: int) -> void:
	current_device_type = dev_type
	current_device_id = dev_id
	GameManager.campaign_player_device_type = dev_type
	GameManager.campaign_player_device_id = dev_id
	_awaiting_control_bind = false
	if dev_type == "joypad" and dev_id >= 0:
		var sx := Input.get_joy_axis(dev_id, JOY_AXIS_LEFT_X)
		var sy := Input.get_joy_axis(dev_id, JOY_AXIS_LEFT_Y)
		_stick_latched = Vector2i(
			-1 if sx <= -STICK_ENGAGE_THRESHOLD else (1 if sx >= STICK_ENGAGE_THRESHOLD else 0),
			-1 if sy <= -STICK_ENGAGE_THRESHOLD else (1 if sy >= STICK_ENGAGE_THRESHOLD else 0)
		)
		_last_stick_step_msec = Time.get_ticks_msec()
	else:
		_stick_latched = Vector2i.ZERO
	if _gate_backdrop:
		_gate_backdrop.visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
		am.suppress_select_for(80)
	_update_device_status_prompts()
	_select_character(selected_index)
	if button_nodes.size() > selected_index:
		button_nodes[selected_index].grab_focus()

func _flash_gate_preset_reminder() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	if not _gate_hint_lbl:
		return
	var is_id := _is_indonesian()
	_gate_hint_lbl.text = (
		"Pilih salah satu kendali di atas untuk memulai."
		if is_id
		else "Choose one of the control presets above to begin."
	)
	_gate_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
