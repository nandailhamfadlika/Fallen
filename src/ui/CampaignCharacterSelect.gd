class_name CampaignCharacterSelect
extends Control

## Dedicated Single Player Character Select for Campaign Mode
## Supports full Keyboard (WASD / Arrows), Gamepad, and Mouse control with responsive layout.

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

	if fade_overlay:
		fade_overlay.color = Color(0, 0, 0, 1)
		var enter_tw = create_tween()
		enter_tw.tween_property(fade_overlay, "color:a", 0.0, 0.25)

	# Hubungkan tombol footer
	btn_back.pressed.connect(_on_back_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	if am:
		am.suppress_select_for(120)
		am.wire_button_sfx(btn_back, "", true)
		am.wire_button_sfx(btn_start, "", true)

	_setup_roster_buttons()
	_build_control_gate_overlay()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(func(_l: String): _update_locale_ui())
	_update_locale_ui()

	_select_character(0)
	_open_control_gate()

func _setup_roster_buttons() -> void:
	button_nodes.clear()
	var children = grid_container.get_children()

	for i in range(children.size()):
		var btn = children[i] as Button
		if btn:
			var char_idx = i
			button_nodes.append(btn)

			# Atur pivot di tengah untuk animasi hover/focus
			btn.resized.connect(func(): btn.pivot_offset = btn.size / 2.0)
			btn.pivot_offset = btn.size / 2.0

			# Sinkronisasi status terkunci/terbuka visual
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
			btn.mouse_entered.connect(func(): _on_button_focused(char_idx))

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
	var header_lbl := get_node_or_null("TopBar/HeaderTitle") as Label
	if header_lbl:
		header_lbl.text = tr("CS_HEADER")
	if btn_back:
		btn_back.text = "◀ " + tr("UI_BACK") + " [ESC]"
	_refresh_control_gate_texts()
	_update_device_status_prompts()
	_select_character(selected_index)

func _select_character(idx: int) -> void:
	selected_index = idx
	var data = CHARACTERS[idx]
	var char_id: String = data["id"]
	var lm := get_node_or_null("/root/LocalizationManager")

	# Update UI Showcase kiri
	hero_name_label.text = data["name"]
	hero_name_label.modulate = data["color"]
	hero_title_label.text = lm.get_character_title(char_id) if lm else data["title"]
	archetype_label.text = data["archetype"]
	archetype_label.modulate = data["color"]
	lore_label.text = lm.get_character_bio(char_id) if lm else data["lore"]

	stat_speed.text = data.get("speed", "★★★☆☆")
	stat_power.text = data.get("power", "★★★☆☆")
	stat_range.text = data.get("range", "★★★☆☆")
	stat_tech.text = data.get("tech", "★★★☆☆")

	if ResourceLoader.exists(data["portrait"]):
		portrait_texture.texture = load(data["portrait"])
	elif ResourceLoader.exists(data["preview"]):
		portrait_texture.texture = load(data["preview"])

	var is_locked = data.get("locked", false)
	if is_locked:
		portrait_texture.modulate = Color(0.4, 0.4, 0.45, 0.8)
		lock_badge.visible = true
		btn_start.disabled = true
		btn_start.text = tr("CS_LOCKED")
		btn_start.modulate = Color(0.6, 0.6, 0.6)
	else:
		portrait_texture.modulate = Color(1.0, 1.0, 1.0, 1.0)
		lock_badge.visible = false
		btn_start.disabled = false
		btn_start.text = tr("CS_START_CAMPAIGN") + " ▶ [%s]" % _get_confirm_key_badge()
		btn_start.modulate = Color(1.0, 0.85, 0.35)

	# Update frame border color
	_update_portrait_border(data["color"], is_locked)

	# Highlight tombol aktif
	for i in range(button_nodes.size()):
		var b = button_nodes[i]
		if i == idx:
			b.modulate = Color(1.15, 1.15, 1.15)
		else:
			b.modulate = Color(0.85, 0.85, 0.85)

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
			new_sb.shadow_size = 8
		portrait_frame.add_theme_stylebox_override("panel", new_sb)

func _animate_button(btn: Button, is_active: bool) -> void:
	var tween = create_tween()
	var target_scale = Vector2(1.06, 1.06) if is_active else Vector2.ONE
	tween.tween_property(btn, "scale", target_scale, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _input(event: InputEvent) -> void:
	if transition_started:
		return

	# Phase 1: Gate "Press Your Control to Start" before unlocking character selection
	if _awaiting_control_bind:
		if event is InputEventMouseMotion:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_on_back_pressed()
				return
			if event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F, KEY_SHIFT]:
				get_viewport().set_input_as_handled()
				_lock_campaign_control("keyboard_wasd", -1)
				return
			if event.physical_keycode in [KEY_I, KEY_J, KEY_K, KEY_L, KEY_H, KEY_U]:
				get_viewport().set_input_as_handled()
				_lock_campaign_control("keyboard_arrows", -1)
				return
			# Any other key (including Arrow keys / Enter / Space): remind user of the 3 presets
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

		if event is InputEventJoypadMotion and absf(event.axis_value) > 0.6 and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			get_viewport().set_input_as_handled()
			_lock_campaign_control("joypad", event.device)
			return

		if event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			_flash_gate_preset_reminder()
			return
		return

	# Phase 2: Enforce ONLY the locked control device (plus Esc & Mouse) during Campaign Character Select
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_ESCAPE:
			return
		if current_device_type == "keyboard_wasd":
			if not (event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_F]):
				get_viewport().set_input_as_handled()
				return
		elif current_device_type == "keyboard_arrows":
			if not (event.physical_keycode in [KEY_I, KEY_J, KEY_K, KEY_L, KEY_H]):
				get_viewport().set_input_as_handled()
				return
		elif current_device_type == "joypad":
			# Block keyboard navigation/confirm when controller was chosen
			get_viewport().set_input_as_handled()
			return

	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if current_device_type != "joypad" or event.device != current_device_id:
			get_viewport().set_input_as_handled()
			return

func _unhandled_input(event: InputEvent) -> void:
	if transition_started or _awaiting_control_bind:
		return

	# ESC / Controller Circle (B): Kembali ke Menu Utama
	if (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE) or (
		current_device_type == "joypad" and event is InputEventJoypadButton and event.pressed and event.device == current_device_id and event.button_index == JOY_BUTTON_B
	):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return

	# Konfirmasi sesuai perangkat yang dikunci
	if current_device_type == "keyboard_wasd" and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
		return
	elif current_device_type == "keyboard_arrows" and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H:
		_on_start_pressed()
		get_viewport().set_input_as_handled()
		return
	elif current_device_type == "joypad" and event is InputEventJoypadButton and event.pressed and event.device == current_device_id and event.button_index == JOY_BUTTON_A:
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

	# Pulse Hero Showcase
	var tween = create_tween().set_parallel(true)
	tween.tween_property(portrait_frame, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK)
	tween.tween_property(btn_start, "scale", Vector2(1.1, 1.1), 0.18)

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
	match current_device_type:
		"keyboard_arrows":
			return "H"
		"joypad":
			return "X"
		_:
			return "F"

func _update_device_status_prompts() -> void:
	if not status_hint:
		return
	var is_id := _is_indonesian()
	match current_device_type:
		"keyboard_arrows":
			status_hint.text = "[IJKL] Pilih Hero  •  [H] Mulai Story  •  [ESC] Kembali" if is_id else "[IJKL] Select Hero  •  [H] Start Story  •  [ESC] Back"
		"joypad":
			status_hint.text = "[STICK / D-PAD] Pilih Hero  •  [X] Mulai Story  •  [O] Kembali" if is_id else "[STICK / D-PAD] Select Hero  •  [X] Start Story  •  [O] Back"
		_:
			status_hint.text = "[WASD] Pilih Hero  •  [F] Mulai Story  •  [ESC] Kembali" if is_id else "[WASD] Select Hero  •  [F] Start Story  •  [ESC] Back"
	status_hint.modulate = Color(0.75, 0.82, 0.92)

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
	panel.custom_minimum_size = Vector2(640.0, 320.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.97)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.95, 0.78, 0.28, 0.95)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	sb.shadow_size = 14
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	_gate_title_lbl = Label.new()
	_gate_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if ResourceLoader.exists("res://assets/fonts/MetalMania-Regular.ttf"):
		_gate_title_lbl.add_theme_font_override("font", load("res://assets/fonts/MetalMania-Regular.ttf") as FontFile)
	_gate_title_lbl.add_theme_font_size_override("font_size", 34)
	_gate_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.30))
	vbox.add_child(_gate_title_lbl)

	_gate_sub_lbl = Label.new()
	_gate_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_sub_lbl.add_theme_font_size_override("font_size", 16)
	_gate_sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	vbox.add_child(_gate_sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	vbox.add_child(cards_row)

	cards_row.add_child(_create_preset_badge("KEYBOARD 1", "WASD + [F]", Color(0.20, 0.85, 1.0)))
	cards_row.add_child(_create_preset_badge("KEYBOARD 2", "IJKL + [H]", Color(1.0, 0.65, 0.25)))
	cards_row.add_child(_create_preset_badge("CONTROLLER", "STICK + [X]", Color(0.40, 0.92, 0.55)))

	_gate_hint_lbl = Label.new()
	_gate_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_hint_lbl.add_theme_font_size_override("font_size", 14)
	_gate_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	vbox.add_child(_gate_hint_lbl)

func _create_preset_badge(hdr_text: String, keys_text: String, accent: Color) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(178.0, 82.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.16, 0.95)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = accent
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	box.add_theme_stylebox_override("panel", st)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	box.add_child(m)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var l1 := Label.new()
	l1.text = hdr_text
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 12)
	l1.add_theme_color_override("font_color", accent)
	vb.add_child(l1)

	var l2 := Label.new()
	l2.text = keys_text
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 18)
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
			"Tekan [F], [H], atau tombol [X] pada Controller untuk memulai  •  [ESC] Kembali"
			if is_id
			else "Press [F], [H], or Controller [X] to begin  •  [ESC] Back"
		)
		_gate_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))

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
		"Gunakan salah satu dari 3 kendali di atas: tekan [WASD / F], [IJKL / H], atau [Controller Stick / X]!"
		if is_id
		else "Please pick one of the 3 presets above: press [WASD / F], [IJKL / H], or [Controller Stick / X]!"
	)
	_gate_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
