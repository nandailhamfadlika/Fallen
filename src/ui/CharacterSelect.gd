class_name CharacterSelect
extends Control

## Character Select Screen - Supports:
## 1) PLAYER VS PLAYER: 4-Player Dynamic Drop-In Lobby (Keyboard WASD/IJKL & Gamepads 0..3)
## 2) PLAYER VS COM: Single-Player 1v1 flow (P1 Character -> COM Character / Random -> AI Difficulty)

const PlayerInputScript = preload("res://src/core/PlayerInput.gd")
const METAL_FONT = preload("res://assets/fonts/MetalMania-Regular.ttf")

const STICK_ENGAGE_THRESHOLD: float = 0.58
const STICK_RELEASE_THRESHOLD: float = 0.32
const STICK_STEP_COOLDOWN_SEC: float = 0.12

const CHARACTERS = [
	{
		"id": "aron",
		"name": "ARON",
		"title": "Speed Brawler",
		"portrait": "res://assets/ui/portraits/portrait_aron.png",
		"preview": "res://assets/characters/aron/idle/idle_01.png",
		"color": Color(0.2, 0.85, 1.0),
		"locked": false
	},
	{
		"id": "om_hami",
		"name": "OM HAMI",
		"title": "Cane Martial Zoner",
		"portrait": "res://assets/ui/portraits/portrait_om_hami.png",
		"preview": "res://assets/characters/om_hami/idle/idle_01.png",
		"color": Color(1.0, 0.75, 0.2),
		"locked": false
	},
	{
		"id": "kemet",
		"name": "KEMET",
		"title": "Claw Assassin",
		"portrait": "res://assets/ui/portraits/portrait_kemet.png",
		"preview": "res://assets/characters/kemet/idle/idle_01.png",
		"color": Color(0.95, 0.35, 0.25),
		"locked": false
	},
	{
		"id": "butler",
		"name": "BUTLER",
		"title": "Cloth Flame Vanguard",
		"portrait": "res://assets/ui/portraits/portrait_butler.png",
		"preview": "res://assets/characters/butler/idle/idle_01.png",
		"color": Color(1.0, 0.82, 0.35),
		"locked": false
	},
	{
		"id": "mike",
		"name": "MIKE",
		"title": "College Chair Vanguard",
		"portrait": "res://assets/ui/portraits/portrait_mike.png",
		"preview": "res://assets/characters/mike/idle/idle_01.png",
		"color": Color(0.95, 0.65, 0.25),
		"locked": false
	},
	{
		"id": "muslan",
		"name": "MUSLAN",
		"title": "The Southern Troubadour",
		"portrait": "res://assets/ui/portraits/portrait_muslan.png",
		"preview": "res://assets/characters/muslan/idle/idle_01.png",
		"color": Color(0.35, 0.7, 0.95),
		"locked": false
	},
	{
		"id": "rin",
		"name": "RIN",
		"title": "The Mystic Weaver",
		"portrait": "res://assets/ui/portraits/portrait_rin.png",
		"preview": "res://assets/characters/rin/idle/idle_01.png",
		"color": Color(0.95, 0.4, 0.65),
		"locked": false
	},
	{
		"id": "sunkibo",
		"name": "SUNKIBO",
		"title": "The Ignored Scion",
		"portrait": "res://assets/ui/portraits/portrait_sunkibo.png",
		"preview": "res://assets/characters/sunkibo/idle/idle_01.png",
		"color": Color(0.9, 0.6, 0.2),
		"locked": false
	}
]

const PLAYER_COLORS = [
	Color(0.2, 0.85, 1.0),   # P1 Cyan
	Color(1.0, 0.35, 0.2),   # P2 Orange / Red
	Color(0.27, 0.88, 0.36), # P3 Green
	Color(0.82, 0.38, 0.98)  # P4 Purple
]

const COM_DIFFICULTY_OPTIONS = [
	{
		"key": "easy",
		"label": "EASY",
		"desc_en": "Slower reaction timing and simpler combat decisions.",
		"desc_id": "Reaksi lebih lambat dan pengambilan keputusan sederhana.",
		"color": Color(0.35, 0.95, 0.5)
	},
	{
		"key": "medium",
		"label": "NORMAL",
		"desc_en": "Balanced reactions, adaptive combos, and tactical defense.",
		"desc_id": "Perilaku seimbang, kombo adaptif, dan pertahanan taktis.",
		"color": Color(1.0, 0.84, 0.3)
	},
	{
		"key": "hard",
		"label": "HARD",
		"desc_en": "Fast reactions, active guard-punishes, and high aggression.",
		"desc_id": "Reaksi cepat, blok & serangan balik tajam, agresi tinggi.",
		"color": Color(1.0, 0.32, 0.3)
	}
]

enum VsComStep {
	WAIT_P1_JOIN,
	P1_SELECT_CHAR,
	COM_SELECT_CHAR,
	SELECT_DIFFICULTY
}

class PlayerSlotState:
	var player_num: int = 1
	var is_joined: bool = false
	var has_selected: bool = false
	var is_ready: bool = false
	var is_disconnected: bool = false
	var device_type: String = "" # "keyboard_wasd", "keyboard_arrows", "joypad", "ai_bot"
	var device_id: int = -1
	var cursor_idx: int = 0
	var input_reader: PlayerInput = null
	var card: PlayerCard = null
	var cursor: Panel = null
	var cursor_tag: Label = null
	var just_joined: bool = false
	# Dedicated UI nav hysteresis & anti-bounce state for joypad D-Pad + Left Stick
	var stick_dir: Vector2i = Vector2i.ZERO
	var prev_nav_dir: Vector2i = Vector2i.ZERO
	var stick_cooldown: float = 0.0

var slots: Array[PlayerSlotState] = []
var is_vs_com: bool = false
var _vs_com_step: VsComStep = VsComStep.WAIT_P1_JOIN
var _com_diff_index: int = 1
var transition_started: bool = false
var transition_generation: int = 0

# UI References
@onready var header_title: Label = $HeaderTitle
@onready var grid_center: Panel = $GridCenter
@onready var grid_container: GridContainer = $GridCenter/GridContainer
@onready var match_status_lbl: Label = $MatchStatusLabel
@onready var join_prompts: Array[Label] = [$P3JoinPrompt, $P4JoinPrompt]

@onready var player_cards: Array[Control] = [
	$PlayerCard1,
	$PlayerCard2,
	$PlayerCard3,
	$PlayerCard4
]

@onready var player_cursors: Array[Panel] = [
	$GridCenter/P1Cursor,
	$GridCenter/P2Cursor,
	$GridCenter/P3Cursor,
	$GridCenter/P4Cursor
]

var slot_nodes: Array[Control] = []
var warning_tween: Tween

# Dynamic VS COM UI widgets
var _random_com_btn: Button = null
var _com_diff_backdrop: ColorRect = null
var _com_diff_title_lbl: Label = null
var _com_diff_sub_lbl: Label = null
var _com_diff_buttons: Array[Button] = []
var _com_diff_desc_labels: Array[Label] = []
var _com_diff_back_btn: Button = null

func _ready() -> void:
	GameManager.game_mode = "pvp"
	is_vs_com = GameManager.is_vs_com_mode()

	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if not resized.is_connected(_update_all_cursors):
		resized.connect(_update_all_cursors)
	if grid_container and not grid_container.sort_children.is_connected(_update_all_cursors):
		grid_container.sort_children.connect(_update_all_cursors)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_bgm("main_menu", 0.4)

	# Kumpulkan node slot karakter & tambahkan nameplate di tiap portrait grid
	slot_nodes.clear()
	for child in grid_container.get_children():
		if child is Control and not child is Panel:
			var idx := slot_nodes.size()
			slot_nodes.append(child)
			child.mouse_filter = Control.MOUSE_FILTER_STOP
			child.gui_input.connect(func(event: InputEvent): _on_slot_gui_input(event, idx))

			if idx < CHARACTERS.size():
				var char_info: Dictionary = CHARACTERS[idx]
				var is_locked: bool = char_info.get("locked", false)
				var lock_icon := child.get_node_or_null("LockOverlay")
				if lock_icon:
					lock_icon.visible = is_locked
				child.modulate = Color(0.45, 0.45, 0.5, 1.0) if is_locked else Color.WHITE
				_ensure_slot_nameplate(child, char_info)

	# Inisialisasi 4 slot
	slots.clear()
	for i in range(4):
		var slot := PlayerSlotState.new()
		slot.player_num = i + 1
		slot.card = player_cards[i] as PlayerCard
		slot.cursor = player_cursors[i]
		slot.cursor.visible = false
		slot.cursor_idx = i % CHARACTERS.size()
		slot.cursor_tag = _ensure_cursor_tag(slot.cursor, i)
		slots.append(slot)

		player_cards[i].visible = (i < 2) if is_vs_com else true
		player_cards[i].set_unjoined()

	for prompt in join_prompts:
		if prompt:
			prompt.visible = false

	_apply_mode_card_layout()

	if is_vs_com:
		_setup_vs_com_ui()

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(func(_l: String): _update_localized_texts())
	_update_localized_texts()
	call_deferred("_update_all_cursors")

func _apply_mode_card_layout() -> void:
	if is_vs_com:
		# 1v1 VS COM: Posisikan kartu P1 & COM simetris di tengah vertikal sejajar GridCenter
		player_cards[0].offset_top = -140.0
		player_cards[0].offset_bottom = 140.0
		player_cards[1].offset_top = -140.0
		player_cards[1].offset_bottom = 140.0
	else:
		player_cards[0].offset_top = -275.0
		player_cards[0].offset_bottom = 5.0
		player_cards[1].offset_top = -275.0
		player_cards[1].offset_bottom = 5.0
		player_cards[2].offset_top = 15.0
		player_cards[2].offset_bottom = 295.0
		player_cards[3].offset_top = 15.0
		player_cards[3].offset_bottom = 295.0

func _ensure_slot_nameplate(slot_ctrl: Control, char_info: Dictionary) -> void:
	if slot_ctrl.get_node_or_null("PortraitNameBar"):
		return
	var bar := ColorRect.new()
	bar.name = "PortraitNameBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -22.0
	bar.offset_bottom = 0.0
	bar.color = Color(0.02, 0.02, 0.04, 0.80)
	slot_ctrl.add_child(bar)

	var lbl := Label.new()
	lbl.name = "NameLabel"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", METAL_FONT)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.text = str(char_info.get("name", ""))
	bar.add_child(lbl)

func _reset_com_slot_standby(prompt_text: String = "WAITING FOR PLAYER 1...") -> void:
	if slots.size() < 2:
		return
	var com_slot := slots[1]
	com_slot.is_joined = false
	com_slot.has_selected = false
	com_slot.is_ready = false
	com_slot.device_type = "ai_bot"
	com_slot.device_id = -1
	com_slot.cursor_idx = 1
	if com_slot.cursor:
		com_slot.cursor.visible = false
	if com_slot.card:
		com_slot.card.set_com_standby(prompt_text, "AI OPPONENT")

func _setup_vs_com_ui() -> void:
	_vs_com_step = VsComStep.WAIT_P1_JOIN
	var cur_diff := GameManager.vs_ai_difficulty.to_lower()
	_com_diff_index = 0 if cur_diff == "easy" else (2 if cur_diff == "hard" else 1)

	# Inisialisasi Slot 2 sebagai kartu COM standby bersih tanpa karakter tertinggal
	_reset_com_slot_standby("WAITING FOR PLAYER 1...")

	# Tombol Random COM di bawah GridCenter
	_random_com_btn = Button.new()
	_random_com_btn.name = "BtnRandomCom"
	_random_com_btn.visible = false
	_random_com_btn.focus_mode = Control.FOCUS_NONE
	_random_com_btn.custom_minimum_size = Vector2(230, 38)
	_random_com_btn.set_anchors_preset(Control.PRESET_CENTER)
	_random_com_btn.offset_left = -115.0
	_random_com_btn.offset_top = 182.0
	_random_com_btn.offset_right = 115.0
	_random_com_btn.offset_bottom = 220.0
	_random_com_btn.add_theme_font_override("font", METAL_FONT)
	_random_com_btn.add_theme_font_size_override("font_size", 18)
	_random_com_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_random_com_btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.75))
	var rnd_normal := StyleBoxFlat.new()
	rnd_normal.bg_color = Color(0.11, 0.05, 0.07, 0.94)
	rnd_normal.set_border_width_all(2)
	rnd_normal.border_color = Color(0.85, 0.58, 0.22, 0.9)
	rnd_normal.set_corner_radius_all(6)
	var rnd_hover := rnd_normal.duplicate() as StyleBoxFlat
	rnd_hover.bg_color = Color(0.28, 0.1, 0.12, 0.98)
	rnd_hover.border_color = Color(1.0, 0.85, 0.35, 1.0)
	_random_com_btn.add_theme_stylebox_override("normal", rnd_normal)
	_random_com_btn.add_theme_stylebox_override("hover", rnd_hover)
	_random_com_btn.add_theme_stylebox_override("pressed", rnd_hover)
	_random_com_btn.text = "RANDOM COM  [R / Y]"
	_random_com_btn.pressed.connect(_on_random_com_pressed)
	add_child(_random_com_btn)

	_build_com_difficulty_modal()

func _build_com_difficulty_modal() -> void:
	_com_diff_backdrop = ColorRect.new()
	_com_diff_backdrop.name = "ComDifficultyModalBackdrop"
	_com_diff_backdrop.visible = false
	_com_diff_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_com_diff_backdrop.color = Color(0.01, 0.01, 0.02, 0.76)
	_com_diff_backdrop.z_index = 30
	add_child(_com_diff_backdrop)

	var panel := Panel.new()
	panel.name = "ComDifficultyPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -270.0
	panel.offset_top = -205.0
	panel.offset_right = 270.0
	panel.offset_bottom = 205.0
	var modal_style := StyleBoxFlat.new()
	modal_style.bg_color = Color(0.06, 0.05, 0.08, 0.98)
	modal_style.set_border_width_all(3)
	modal_style.border_color = Color(0.78, 0.22, 0.26, 1.0)
	modal_style.set_corner_radius_all(12)
	modal_style.shadow_color = Color(0, 0, 0, 0.85)
	modal_style.shadow_size = 20
	panel.add_theme_stylebox_override("panel", modal_style)
	_com_diff_backdrop.add_child(panel)

	_com_diff_title_lbl = Label.new()
	_com_diff_title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_com_diff_title_lbl.offset_top = 16.0
	_com_diff_title_lbl.offset_bottom = 48.0
	_com_diff_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_com_diff_title_lbl.add_theme_font_override("font", METAL_FONT)
	_com_diff_title_lbl.add_theme_font_size_override("font_size", 26)
	_com_diff_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_com_diff_title_lbl.text = "SELECT COM DIFFICULTY"
	panel.add_child(_com_diff_title_lbl)

	_com_diff_sub_lbl = Label.new()
	_com_diff_sub_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_com_diff_sub_lbl.offset_top = 48.0
	_com_diff_sub_lbl.offset_bottom = 70.0
	_com_diff_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_com_diff_sub_lbl.add_theme_font_size_override("font_size", 13)
	_com_diff_sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.86))
	_com_diff_sub_lbl.text = "Choose COM reaction speed and combat decision intelligence"
	panel.add_child(_com_diff_sub_lbl)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -230.0
	vbox.offset_top = -115.0
	vbox.offset_right = 230.0
	vbox.offset_bottom = 130.0
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_com_diff_buttons.clear()
	_com_diff_desc_labels.clear()
	for i in range(COM_DIFFICULTY_OPTIONS.size()):
		var opt: Dictionary = COM_DIFFICULTY_OPTIONS[i]
		var btn := Button.new()
		btn.name = "BtnDiff_" + str(opt["label"])
		btn.custom_minimum_size = Vector2(460, 68)
		btn.focus_mode = Control.FOCUS_NONE
		var idx := i
		btn.mouse_entered.connect(func():
			if _com_diff_index != idx:
				_com_diff_index = idx
				_refresh_com_difficulty_highlight()
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select")
		)
		btn.pressed.connect(func(): _confirm_com_difficulty(idx))
		vbox.add_child(btn)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var tv := VBoxContainer.new()
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_theme_constant_override("separation", 2)
		margin.add_child(tv)

		var hdr := Label.new()
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_theme_font_override("font", METAL_FONT)
		hdr.add_theme_font_size_override("font_size", 21)
		hdr.add_theme_color_override("font_color", opt["color"])
		hdr.text = str(opt["label"])
		tv.add_child(hdr)

		var dsc := Label.new()
		dsc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dsc.add_theme_font_size_override("font_size", 12)
		dsc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
		dsc.text = str(opt["desc_en"])
		tv.add_child(dsc)

		_com_diff_buttons.append(btn)
		_com_diff_desc_labels.append(dsc)

	_com_diff_back_btn = Button.new()
	_com_diff_back_btn.name = "BtnComDiffBack"
	_com_diff_back_btn.focus_mode = Control.FOCUS_NONE
	_com_diff_back_btn.custom_minimum_size = Vector2(150, 36)
	_com_diff_back_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_com_diff_back_btn.offset_left = -75.0
	_com_diff_back_btn.offset_top = -50.0
	_com_diff_back_btn.offset_right = 75.0
	_com_diff_back_btn.offset_bottom = -14.0
	_com_diff_back_btn.add_theme_font_override("font", METAL_FONT)
	_com_diff_back_btn.add_theme_font_size_override("font_size", 18)
	var back_st := StyleBoxFlat.new()
	back_st.bg_color = Color(0.18, 0.1, 0.12, 1.0)
	back_st.set_border_width_all(1)
	back_st.border_color = Color(0.65, 0.25, 0.3, 1.0)
	back_st.set_corner_radius_all(6)
	_com_diff_back_btn.add_theme_stylebox_override("normal", back_st)
	_com_diff_back_btn.add_theme_stylebox_override("hover", back_st)
	_com_diff_back_btn.add_theme_stylebox_override("pressed", back_st)
	_com_diff_back_btn.text = "BACK"
	_com_diff_back_btn.pressed.connect(_close_com_difficulty_modal)
	panel.add_child(_com_diff_back_btn)

	_refresh_com_difficulty_highlight()

func _refresh_com_difficulty_highlight() -> void:
	for i in range(_com_diff_buttons.size()):
		var opt: Dictionary = COM_DIFFICULTY_OPTIONS[i]
		var accent: Color = opt["color"]
		var is_sel: bool = (i == _com_diff_index)
		var st := StyleBoxFlat.new()
		st.set_corner_radius_all(6)
		if is_sel:
			st.bg_color = Color(lerpf(0.16, accent.r, 0.2), lerpf(0.08, accent.g, 0.2), lerpf(0.1, accent.b, 0.2), 0.98)
			st.set_border_width_all(3)
			st.border_color = accent
			st.shadow_color = Color(accent.r, accent.g, accent.b, 0.45)
			st.shadow_size = 10
		else:
			st.bg_color = Color(0.12, 0.08, 0.1, 0.92)
			st.set_border_width_all(1)
			st.border_color = Color(0.45, 0.22, 0.26, 0.8)
		_com_diff_buttons[i].add_theme_stylebox_override("normal", st)
		_com_diff_buttons[i].add_theme_stylebox_override("hover", st)
		_com_diff_buttons[i].add_theme_stylebox_override("pressed", st)

func _ensure_cursor_tag(cursor: Panel, slot_idx: int) -> Label:
	if not cursor:
		return null
	var existing := cursor.get_node_or_null("PlayerTag") as Label
	if existing:
		return existing
	var tag := Label.new()
	tag.name = "PlayerTag"
	tag.text = "P%d" % (slot_idx + 1)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", PLAYER_COLORS[slot_idx])
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	tag.add_theme_constant_override("outline_size", 4)
	tag.size = Vector2(44, 18)
	match slot_idx:
		0:
			tag.set_anchors_preset(Control.PRESET_TOP_LEFT)
			tag.position = Vector2(4, 2)
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		1:
			tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			tag.offset_left = -46
			tag.offset_top = 2
			tag.offset_right = -4
			tag.offset_bottom = 20
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		2:
			tag.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			tag.offset_left = 4
			tag.offset_top = -20
			tag.offset_right = 46
			tag.offset_bottom = -2
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		3:
			tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			tag.offset_left = -46
			tag.offset_top = -20
			tag.offset_right = -4
			tag.offset_bottom = -2
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cursor.add_child(tag)
	return tag

func _update_localized_texts() -> void:
	if header_title:
		header_title.text = "PLAYER VS COM" if is_vs_com else tr("CS_HEADER")
	var hint := get_node_or_null("HintLabel") as Label
	if hint:
		var sm := GameManager.ensure_settings_manager()
		var confirm := "[%s / %s / A]" % [sm.key_label("keyboard_wasd", "attack"), sm.key_label("keyboard_arrows", "attack")]
		var cancel := "[%s / %s / B]" % [sm.key_label("keyboard_wasd", "dodge"), sm.key_label("keyboard_arrows", "dodge")]
		hint.text = tr("CS_HINT_CONTROLS").replace("[ESC]", "[ESC / B]").replace("[F / H / A]", confirm).replace("[SHIFT / U / B]", cancel)
	if is_vs_com and not _com_diff_desc_labels.is_empty():
		var lm := get_node_or_null("/root/LocalizationManager")
		var is_id: bool = lm != null and lm.has_method("get_locale") and String(lm.call("get_locale")) == "id"
		if _com_diff_title_lbl:
			_com_diff_title_lbl.text = "PILIH KESULITAN COM" if is_id else "SELECT COM DIFFICULTY"
		if _com_diff_sub_lbl:
			_com_diff_sub_lbl.text = "Pilih kecepatan reaksi dan kecerdasan bertarung COM" if is_id else "Choose COM reaction speed and combat decision intelligence"
		for i in range(_com_diff_desc_labels.size()):
			var opt: Dictionary = COM_DIFFICULTY_OPTIONS[i]
			_com_diff_desc_labels[i].text = str(opt["desc_id"] if is_id else opt["desc_en"])
		if _com_diff_back_btn:
			_com_diff_back_btn.text = tr("UI_BACK")
	_update_status_banner()
	for slot in slots:
		if slot.card:
			slot.card.refresh_texts()

func _format_device_name(dev_type: String, dev_id: int) -> String:
	match dev_type:
		"keyboard_wasd", "keyboard_arrows":
			return "KEYBOARD (%s)" % GameManager.ensure_settings_manager().direction_label(dev_type)
		"joypad":
			return "CONTROLLER %d" % (dev_id + 1)
		"ai_bot":
			return "AI OPPONENT"
		_:
			return "UNKNOWN"

func _join_player(slot_idx: int, dev_type: String, dev_id: int, initial_char_idx: int = -1) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	if is_vs_com and slot_idx != 0:
		return false

	var slot := slots[slot_idx]
	if slot.is_joined:
		return false
	if _is_device_already_joined(dev_type, dev_id):
		return false

	slot.is_joined = true
	slot.has_selected = false
	slot.is_ready = false
	slot.is_disconnected = false
	slot.just_joined = true
	slot.device_type = dev_type
	slot.device_id = dev_id
	slot.stick_dir = Vector2i.ZERO
	slot.prev_nav_dir = Vector2i.ZERO
	slot.stick_cooldown = 0.0

	if initial_char_idx >= 0 and initial_char_idx < CHARACTERS.size():
		slot.cursor_idx = initial_char_idx
	else:
		slot.cursor_idx = slot_idx % CHARACTERS.size()

	slot.input_reader = PlayerInputScript.new()
	slot.input_reader.player_slot = slot.player_num
	match dev_type:
		"keyboard_wasd":
			slot.input_reader.device_type = slot.input_reader.DeviceType.KEYBOARD_WASD
		"keyboard_arrows":
			slot.input_reader.device_type = slot.input_reader.DeviceType.KEYBOARD_ARROWS
		"joypad":
			slot.input_reader.device_type = slot.input_reader.DeviceType.JOYPAD
			slot.input_reader.joypad_id = dev_id

	_sync_and_clear_slot_input(slot)

	slot.card.set_joined(_format_device_name(dev_type, dev_id), CHARACTERS[slot.cursor_idx])
	slot.card.visible = true
	slot.card.play_join_transition()
	slot.cursor.visible = true
	_update_cursor_style(slot_idx)

	if is_vs_com:
		_vs_com_step = VsComStep.P1_SELECT_CHAR
		_reset_com_slot_standby("STANDBY FOR P1...")

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")

	call_deferred("_update_cursor_position", slot_idx)
	_update_status_banner()
	return true

func _sync_and_clear_reader(reader: PlayerInput) -> void:
	if not reader:
		return
	reader.update()
	reader.attack_just_pressed = false
	reader.jump_just_pressed = false
	reader.dodge_just_pressed = false
	reader.confirm_just_pressed = false
	reader.cancel_just_pressed = false
	reader.start_just_pressed = false
	reader.up_just_pressed = false
	reader.down_just_pressed = false
	reader.left_just_pressed = false
	reader.right_just_pressed = false

func _sync_and_clear_slot_input(slot: PlayerSlotState) -> void:
	if not slot:
		return
	_sync_and_clear_reader(slot.input_reader)
	if slot.device_type == "joypad" and slot.device_id >= 0:
		var sx := Input.get_joy_axis(slot.device_id, JOY_AXIS_LEFT_X)
		var sy := Input.get_joy_axis(slot.device_id, JOY_AXIS_LEFT_Y)
		var cur_x := -1 if sx <= -STICK_ENGAGE_THRESHOLD else (1 if sx >= STICK_ENGAGE_THRESHOLD else 0)
		var cur_y := -1 if sy <= -STICK_ENGAGE_THRESHOLD else (1 if sy >= STICK_ENGAGE_THRESHOLD else 0)
		slot.stick_dir = Vector2i(cur_x, cur_y)
		var dl := Input.is_joy_button_pressed(slot.device_id, JOY_BUTTON_DPAD_LEFT)
		var dr := Input.is_joy_button_pressed(slot.device_id, JOY_BUTTON_DPAD_RIGHT)
		var du := Input.is_joy_button_pressed(slot.device_id, JOY_BUTTON_DPAD_UP)
		var dd := Input.is_joy_button_pressed(slot.device_id, JOY_BUTTON_DPAD_DOWN)
		var nx := -1 if (dl or cur_x < 0) else (1 if (dr or cur_x > 0) else 0)
		var ny := -1 if (du or cur_y < 0) else (1 if (dd or cur_y > 0) else 0)
		slot.prev_nav_dir = Vector2i(nx, ny)
	else:
		slot.stick_dir = Vector2i.ZERO
		slot.prev_nav_dir = Vector2i.ZERO
	slot.stick_cooldown = 0.0

func _poll_slot_grid_dir(slot: PlayerSlotState, delta: float) -> Vector2i:
	if not slot or not slot.input_reader:
		return Vector2i.ZERO

	# Keyboard slots use exact physical-key rising edges from PlayerInput
	if slot.device_type != "joypad" or slot.device_id < 0:
		return _read_grid_dir(slot.input_reader)

	# Joypad slots use Schmitt-trigger hysteresis on Left Stick + crisp D-Pad edge detection
	# so D-Pad never double-steps and Left Stick noise near deadzone never causes uncontrolled jumps.
	slot.stick_cooldown = maxf(0.0, slot.stick_cooldown - delta)
	var jid := slot.device_id
	var sx := Input.get_joy_axis(jid, JOY_AXIS_LEFT_X)
	var sy := Input.get_joy_axis(jid, JOY_AXIS_LEFT_Y)

	var prev_sx := slot.stick_dir.x
	var next_sx := prev_sx
	if prev_sx < 0:
		if sx > -STICK_RELEASE_THRESHOLD:
			next_sx = 1 if sx >= STICK_ENGAGE_THRESHOLD else 0
	elif prev_sx > 0:
		if sx < STICK_RELEASE_THRESHOLD:
			next_sx = -1 if sx <= -STICK_ENGAGE_THRESHOLD else 0
	else:
		if sx <= -STICK_ENGAGE_THRESHOLD:
			next_sx = -1
		elif sx >= STICK_ENGAGE_THRESHOLD:
			next_sx = 1

	var prev_sy := slot.stick_dir.y
	var next_sy := prev_sy
	if prev_sy < 0:
		if sy > -STICK_RELEASE_THRESHOLD:
			next_sy = 1 if sy >= STICK_ENGAGE_THRESHOLD else 0
	elif prev_sy > 0:
		if sy < STICK_RELEASE_THRESHOLD:
			next_sy = -1 if sy <= -STICK_ENGAGE_THRESHOLD else 0
	else:
		if sy <= -STICK_ENGAGE_THRESHOLD:
			next_sy = -1
		elif sy >= STICK_ENGAGE_THRESHOLD:
			next_sy = 1

	var stick_changed := (next_sx != prev_sx) or (next_sy != prev_sy)
	slot.stick_dir = Vector2i(next_sx, next_sy)

	var dpad_x := 0
	if Input.is_joy_button_pressed(jid, JOY_BUTTON_DPAD_LEFT):
		dpad_x = -1
	elif Input.is_joy_button_pressed(jid, JOY_BUTTON_DPAD_RIGHT):
		dpad_x = 1

	var dpad_y := 0
	if Input.is_joy_button_pressed(jid, JOY_BUTTON_DPAD_UP):
		dpad_y = -1
	elif Input.is_joy_button_pressed(jid, JOY_BUTTON_DPAD_DOWN):
		dpad_y = 1

	var cur_x := dpad_x if dpad_x != 0 else next_sx
	var cur_y := dpad_y if dpad_y != 0 else next_sy

	var step := Vector2i.ZERO
	if cur_x != 0 and cur_x != slot.prev_nav_dir.x:
		if dpad_x != 0 or slot.stick_cooldown <= 0.0:
			step.x = cur_x
	elif cur_y != 0 and cur_y != slot.prev_nav_dir.y:
		if dpad_y != 0 or slot.stick_cooldown <= 0.0:
			step.y = cur_y

	slot.prev_nav_dir = Vector2i(cur_x, cur_y)
	if step != Vector2i.ZERO and dpad_x == 0 and dpad_y == 0 and stick_changed:
		slot.stick_cooldown = STICK_STEP_COOLDOWN_SEC
	return step

func _leave_player(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var slot := slots[slot_idx]
	if not slot.is_joined:
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")

	transition_generation += 1
	transition_started = false
	slot.is_joined = false
	slot.has_selected = false
	slot.is_ready = false
	slot.is_disconnected = false
	slot.just_joined = false
	slot.device_type = ""
	slot.device_id = -1
	slot.input_reader = null
	slot.stick_dir = Vector2i.ZERO
	slot.prev_nav_dir = Vector2i.ZERO
	slot.stick_cooldown = 0.0
	slot.cursor.visible = false

	slot.card.set_unjoined()
	slot.card.play_leave_transition()

	if is_vs_com and slot_idx == 0:
		_vs_com_step = VsComStep.WAIT_P1_JOIN
		if _random_com_btn:
			_random_com_btn.visible = false
		if _com_diff_backdrop:
			_com_diff_backdrop.visible = false
		_reset_com_slot_standby("WAITING FOR PLAYER 1...")

	_update_status_banner()

func _is_device_already_joined(dev_type: String, dev_id: int) -> bool:
	for slot in slots:
		if slot.is_joined:
			if slot.device_type == dev_type and slot.device_id == dev_id:
				return true
	return false

func _find_slot_by_device(dev_type: String, dev_id: int) -> int:
	for i in range(slots.size()):
		var slot := slots[i]
		if slot.is_joined and slot.device_type == dev_type and slot.device_id == dev_id:
			return i
	return -1

func _find_first_empty_slot() -> int:
	if is_vs_com:
		return 0 if not slots[0].is_joined else -1
	for i in range(slots.size()):
		if not slots[i].is_joined:
			return i
	return -1

func _can_return_with_pad(device: int) -> bool:
	# Empty lobby or sole owner without a locked choice returns to Main Menu.
	# Other states are handled by the slot reader (Cancel choice, Unready, COM steps).
	for slot in slots:
		if not slot.is_joined:
			continue
		if slot.device_type != "joypad" or slot.device_id != device or slot.is_disconnected:
			return false
		if slot.has_selected or slot.is_ready:
			return false
	return true

func _return_to_main_menu() -> void:
	transition_started = true
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	GameManager.go_to_main_menu()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if not key_ev.pressed or key_ev.echo:
			return
		if key_ev.physical_keycode == KEY_ESCAPE or key_ev.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if transition_started:
				return
			if is_vs_com:
				if _vs_com_step == VsComStep.SELECT_DIFFICULTY:
					_close_com_difficulty_modal()
					return
				if _vs_com_step == VsComStep.COM_SELECT_CHAR:
					_back_to_vs_com_p1_select()
					return
			_return_to_main_menu()
			return

		if transition_started:
			return

		# Shortcut Random COM [R] saat memilih karakter COM
		if is_vs_com and _vs_com_step == VsComStep.COM_SELECT_CHAR and key_ev.physical_keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_on_random_com_pressed()
			return

		var sm_cfg := get_node_or_null("/root/SettingsManager")
		var p1_atk_key: int = int(sm_cfg.call("get_keyboard_binding", "keyboard_wasd", "attack")) if sm_cfg else KEY_F
		var p2_atk_key: int = int(sm_cfg.call("get_keyboard_binding", "keyboard_arrows", "attack")) if sm_cfg else KEY_H

		# Join Keyboard P1 ([Bound Attack Key] / [SPACE])
		if key_ev.physical_keycode == p1_atk_key or key_ev.physical_keycode == KEY_SPACE:
			if not _is_device_already_joined("keyboard_wasd", -1):
				var empty_idx := _find_first_empty_slot()
				if empty_idx != -1:
					_join_player(empty_idx, "keyboard_wasd", -1)
					get_viewport().set_input_as_handled()
			return

		# Join Keyboard P2 ([Bound Attack Key] / [ENTER] / [KP_ENTER])
		if key_ev.physical_keycode == p2_atk_key or key_ev.physical_keycode == KEY_ENTER or key_ev.physical_keycode == KEY_KP_ENTER:
			if not _is_device_already_joined("keyboard_arrows", -1):
				var empty_idx := _find_first_empty_slot()
				if empty_idx != -1:
					_join_player(empty_idx, "keyboard_arrows", -1)
					get_viewport().set_input_as_handled()
			return

	elif event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
		if not joy_event.pressed or transition_started or joy_event.device < 0:
			return
		if joy_event.is_action_pressed("ui_cancel") and _can_return_with_pad(joy_event.device):
			get_viewport().set_input_as_handled()
			_return_to_main_menu()
			return

		# Shortcut Random COM [Y / Triangle] pada controller P1 saat memilih karakter COM
		if is_vs_com and _vs_com_step == VsComStep.COM_SELECT_CHAR:
			if slots[0].is_joined and slots[0].device_type == "joypad" and slots[0].device_id == joy_event.device:
				if joy_event.button_index == JOY_BUTTON_Y:
					get_viewport().set_input_as_handled()
					_on_random_com_pressed()
					return

		if joy_event.button_index != JOY_BUTTON_START and joy_event.button_index != JOY_BUTTON_A:
			return

		if not _is_device_already_joined("joypad", joy_event.device):
			var empty_idx := _find_first_empty_slot()
			if empty_idx != -1:
				_join_player(empty_idx, "joypad", joy_event.device)
				get_viewport().set_input_as_handled()

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	for slot_idx in range(slots.size()):
		var slot := slots[slot_idx]
		if not slot.is_joined or slot.device_type != "joypad" or slot.device_id != device:
			continue

		if not connected:
			transition_generation += 1
			transition_started = false
			slot.is_disconnected = true
			slot.card.set_disconnected_state(true)
			_update_cursor_style(slot_idx)
			_update_status_banner()
			var am := get_node_or_null("/root/AudioManager")
			if am:
				am.play_sfx("back")
		else:
			slot.is_disconnected = false
			slot.just_joined = true
			_sync_and_clear_slot_input(slot)
			slot.card.set_disconnected_state(false)
			_update_cursor_style(slot_idx)
			var am := get_node_or_null("/root/AudioManager")
			if am:
				am.play_sfx("confirm")
			if is_vs_com:
				_update_status_banner()
			else:
				_check_all_ready()

func _process(delta: float) -> void:
	if transition_started:
		return

	if is_vs_com:
		_process_vs_com_input(delta)
		return

	# PLAYER VS PLAYER: Proses input masing-masing slot secara independen
	for i in range(slots.size()):
		var slot := slots[i]
		if not slot.is_joined or slot.input_reader == null or slot.is_disconnected:
			continue

		slot.input_reader.update()

		if slot.just_joined:
			if (not slot.input_reader.confirm_held and
				not slot.input_reader.start_held and
				not slot.input_reader.attack_held and
				not slot.input_reader.jump_held):
				slot.just_joined = false
			continue

		if slot.is_ready:
			if slot.input_reader.cancel_just_pressed:
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("back")
				# Step down from READY -> CHARACTER_SELECTED (Unready), keeping chosen character locked
				slot.is_ready = false
				slot.has_selected = true
				slot.card.set_selection_state(PlayerCard.SlotState.CHARACTER_SELECTED)
				_update_cursor_style(i)
				_update_status_banner()
			continue

		if slot.has_selected:
			if slot.input_reader.confirm_just_pressed or slot.input_reader.start_just_pressed:
				_try_ready_slot(i)
			elif slot.input_reader.cancel_just_pressed:
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("back")
				# Step down from CHARACTER_SELECTED -> SELECTING (Cancel pilihan)
				slot.has_selected = false
				slot.card.set_selection_state(PlayerCard.SlotState.SELECTING)
				_update_cursor_style(i)
				_update_status_banner()
			continue

		var move_dir := _poll_slot_grid_dir(slot, delta)
		if move_dir != Vector2i.ZERO:
			slot.cursor_idx = _navigate_grid(slot.cursor_idx, move_dir)
			slot.card.update_character(CHARACTERS[slot.cursor_idx])
			_update_cursor_position(i)
			var am := get_node_or_null("/root/AudioManager")
			if am:
				am.play_sfx("select")

		if slot.input_reader.start_just_pressed:
			_try_ready_slot(i)
		elif slot.input_reader.confirm_just_pressed:
			_try_select_character(i)
		elif slot.input_reader.cancel_just_pressed:
			_leave_player(i)

# ==============================================================================
# PLAYER VS COM SINGLE-PLAYER FLOW
# ==============================================================================

func _process_vs_com_input(delta: float) -> void:
	var p1 := slots[0]
	if not p1.is_joined or p1.input_reader == null or p1.is_disconnected:
		return

	p1.input_reader.update()

	if p1.just_joined:
		if (not p1.input_reader.confirm_held and
			not p1.input_reader.start_held and
			not p1.input_reader.attack_held and
			not p1.input_reader.jump_held):
			p1.just_joined = false
		return

	var move_dir := _poll_slot_grid_dir(p1, delta)

	match _vs_com_step:
		VsComStep.P1_SELECT_CHAR:
			if move_dir != Vector2i.ZERO:
				p1.cursor_idx = _navigate_grid(p1.cursor_idx, move_dir)
				p1.card.update_character(CHARACTERS[p1.cursor_idx])
				_update_cursor_position(0)
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select")

			if p1.input_reader.confirm_just_pressed or p1.input_reader.start_just_pressed:
				_lock_vs_com_p1_character()
			elif p1.input_reader.cancel_just_pressed:
				_leave_player(0)

		VsComStep.COM_SELECT_CHAR:
			var com := slots[1]
			if move_dir != Vector2i.ZERO:
				com.cursor_idx = _navigate_grid(com.cursor_idx, move_dir)
				com.card.set_com_card("AI OPPONENT", CHARACTERS[com.cursor_idx], PlayerCard.SlotState.SELECTING, "SELECT COM FIGHTER...")
				_update_cursor_position(1)
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select")

			if p1.input_reader.confirm_just_pressed or p1.input_reader.start_just_pressed:
				_lock_vs_com_opponent_and_open_difficulty()
			elif p1.input_reader.cancel_just_pressed:
				_back_to_vs_com_p1_select()

		VsComStep.SELECT_DIFFICULTY:
			if move_dir.y < 0:
				_com_diff_index = (_com_diff_index - 1 + COM_DIFFICULTY_OPTIONS.size()) % COM_DIFFICULTY_OPTIONS.size()
				_refresh_com_difficulty_highlight()
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select")
			elif move_dir.y > 0:
				_com_diff_index = (_com_diff_index + 1) % COM_DIFFICULTY_OPTIONS.size()
				_refresh_com_difficulty_highlight()
				var am := get_node_or_null("/root/AudioManager")
				if am:
					am.play_sfx("select")
			elif p1.input_reader.confirm_just_pressed or p1.input_reader.start_just_pressed:
				_confirm_com_difficulty(_com_diff_index)
			elif p1.input_reader.cancel_just_pressed:
				_close_com_difficulty_modal()

func _read_grid_dir(reader: PlayerInput) -> Vector2i:
	var move_dir := Vector2i.ZERO
	if reader.left_just_pressed:
		move_dir.x = -1
	elif reader.right_just_pressed:
		move_dir.x = 1
	elif reader.up_just_pressed:
		move_dir.y = -1
	elif reader.down_just_pressed:
		move_dir.y = 1
	return move_dir

func _lock_vs_com_p1_character() -> void:
	var p1 := slots[0]
	var char_data: Dictionary = CHARACTERS[p1.cursor_idx]
	if char_data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("back")
		_show_warning(tr("CS_WARN_LOCKED") % p1.player_num)
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")

	p1.has_selected = true
	p1.is_ready = true
	p1.card.set_selection_state(PlayerCard.SlotState.READY)
	_update_cursor_style(0)

	# Aktifkan pemilihan karakter COM tanpa butuh perangkat kedua
	var com := slots[1]
	com.is_joined = true
	com.has_selected = false
	com.is_ready = false
	com.device_type = "ai_bot"
	com.device_id = -1
	com.cursor_idx = (p1.cursor_idx + 1) % CHARACTERS.size()
	com.card.set_com_card("AI OPPONENT", CHARACTERS[com.cursor_idx], PlayerCard.SlotState.SELECTING, "SELECT COM FIGHTER...")
	com.cursor.visible = true
	_update_cursor_style(1)
	call_deferred("_update_cursor_position", 1)

	_vs_com_step = VsComStep.COM_SELECT_CHAR
	if _random_com_btn:
		_random_com_btn.visible = true
	_update_status_banner()

func _back_to_vs_com_p1_select() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")

	# Bersihkan seluruh state pemilihan COM agar tidak ada karakter tertinggal
	_reset_com_slot_standby("STANDBY FOR P1...")

	if _random_com_btn:
		_random_com_btn.visible = false

	var p1 := slots[0]
	p1.has_selected = false
	p1.is_ready = false
	p1.card.set_selection_state(PlayerCard.SlotState.SELECTING)
	_update_cursor_style(0)
	_sync_and_clear_slot_input(p1)

	_vs_com_step = VsComStep.P1_SELECT_CHAR
	_update_status_banner()

func _on_random_com_pressed() -> void:
	if not is_vs_com or _vs_com_step != VsComStep.COM_SELECT_CHAR or transition_started:
		return
	var unlocked_indices: Array[int] = []
	for i in range(CHARACTERS.size()):
		if not CHARACTERS[i].get("locked", false):
			unlocked_indices.append(i)
	if unlocked_indices.is_empty():
		return
	var com := slots[1]
	var chosen_idx: int = unlocked_indices[randi() % unlocked_indices.size()]
	if unlocked_indices.size() > 1 and chosen_idx == com.cursor_idx:
		chosen_idx = unlocked_indices[(unlocked_indices.find(chosen_idx) + 1 + (randi() % (unlocked_indices.size() - 1))) % unlocked_indices.size()]
	com.cursor_idx = chosen_idx
	com.card.set_com_card("AI OPPONENT", CHARACTERS[com.cursor_idx], PlayerCard.SlotState.SELECTING, "RANDOM COM SELECTED")
	_update_cursor_position(1)
	_lock_vs_com_opponent_and_open_difficulty()

func _lock_vs_com_opponent_and_open_difficulty() -> void:
	var com := slots[1]
	var char_data: Dictionary = CHARACTERS[com.cursor_idx]
	if char_data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("back")
		_show_warning("COM: Fighter is locked!")
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")

	com.has_selected = true
	com.is_ready = false
	com.card.set_com_card("AI OPPONENT", CHARACTERS[com.cursor_idx], PlayerCard.SlotState.CHARACTER_SELECTED, "SELECT DIFFICULTY...")
	_update_cursor_style(1)

	if _random_com_btn:
		_random_com_btn.visible = false
	_vs_com_step = VsComStep.SELECT_DIFFICULTY
	_sync_and_clear_slot_input(slots[0])
	_refresh_com_difficulty_highlight()
	if _com_diff_backdrop:
		_com_diff_backdrop.visible = true
	_update_status_banner()

func _close_com_difficulty_modal() -> void:
	if _com_diff_backdrop:
		_com_diff_backdrop.visible = false
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	var com := slots[1]
	com.has_selected = false
	com.is_ready = false
	com.card.set_com_card("AI OPPONENT", CHARACTERS[com.cursor_idx], PlayerCard.SlotState.SELECTING, "SELECT COM FIGHTER...")
	_update_cursor_style(1)
	if _random_com_btn:
		_random_com_btn.visible = true
	_vs_com_step = VsComStep.COM_SELECT_CHAR
	_sync_and_clear_slot_input(slots[0])
	_update_status_banner()

func _confirm_com_difficulty(diff_idx: int) -> void:
	if transition_started or diff_idx < 0 or diff_idx >= COM_DIFFICULTY_OPTIONS.size():
		return
	var p1 := slots[0]
	if not p1.is_joined or p1.is_disconnected:
		return

	_com_diff_index = diff_idx
	var opt: Dictionary = COM_DIFFICULTY_OPTIONS[diff_idx]
	var diff_key: String = str(opt["key"])
	var diff_label: String = str(opt["label"])

	if _com_diff_backdrop:
		_com_diff_backdrop.visible = false

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")

	GameManager.vs_ai_difficulty = diff_key
	var com := slots[1]
	com.has_selected = true
	com.is_ready = true
	com.card.set_com_card("AI • %s" % diff_label, CHARACTERS[com.cursor_idx], PlayerCard.SlotState.READY, "COM READY! (%s)" % diff_label)
	_update_cursor_style(1)

	_launch_vs_com_match(diff_key)

func _launch_vs_com_match(diff_key: String) -> void:
	if transition_started:
		return
	var p1 := slots[0]
	var com := slots[1]
	if not p1.is_joined or p1.is_disconnected:
		return

	transition_started = true
	transition_generation += 1
	var generation := transition_generation
	match_status_lbl.text = tr("CS_STATUS_PREPARE_BATTLE")
	match_status_lbl.modulate = Color(1.0, 0.2, 0.2)

	var tween := create_tween()
	tween.tween_property(match_status_lbl, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_property(match_status_lbl, "scale", Vector2(1.0, 1.0), 0.2)

	await get_tree().create_timer(0.85).timeout
	if not is_inside_tree() or not transition_started or generation != transition_generation:
		return
	if not p1.is_joined or p1.is_disconnected:
		transition_started = false
		_update_status_banner()
		return

	var roster: Array[Dictionary] = [
		{
			"player_id": 1,
			"is_joined": true,
			"is_ready": true,
			"device_type": p1.device_type,
			"device_id": p1.device_id,
			"character": CHARACTERS[p1.cursor_idx]["id"],
			"color": PLAYER_COLORS[0]
		},
		{
			"player_id": 2,
			"is_joined": true,
			"is_ready": true,
			"device_type": "ai_bot",
			"device_id": -1,
			"is_ai": true,
			"difficulty": diff_key,
			"character": CHARACTERS[com.cursor_idx]["id"],
			"color": PLAYER_COLORS[1]
		}
	]
	if not GameManager.start_pvp_multi(roster):
		transition_started = false
		_update_status_banner()
		return
	GameManager.go_to_stage_select()

# ==============================================================================
# SHARED PVP HELPERS
# ==============================================================================

func _try_select_character(slot_idx: int) -> void:
	var slot := slots[slot_idx]
	var char_data: Dictionary = CHARACTERS[slot.cursor_idx]
	if char_data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("back")
		_show_warning(tr("CS_WARN_LOCKED") % slot.player_num)
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	slot.has_selected = true
	slot.is_ready = false
	slot.card.set_selection_state(PlayerCard.SlotState.CHARACTER_SELECTED)
	_update_cursor_style(slot_idx)
	_update_status_banner()

func _try_ready_slot(slot_idx: int) -> void:
	var slot := slots[slot_idx]
	var char_data: Dictionary = CHARACTERS[slot.cursor_idx]
	if char_data.get("locked", false):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("back")
		_show_warning(tr("CS_WARN_LOCKED") % slot.player_num)
		return

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	slot.has_selected = true
	slot.is_ready = true
	slot.card.set_selection_state(PlayerCard.SlotState.READY)
	_update_cursor_style(slot_idx)
	_check_all_ready()

func _update_cursor_style(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var slot := slots[slot_idx]
	if not slot.cursor:
		return
	var base_color: Color = PLAYER_COLORS[slot_idx]
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	if slot.is_disconnected:
		style.bg_color = Color(0.8, 0.15, 0.1, 0.12)
		style.border_color = Color(1.0, 0.3, 0.2, 0.75)
		style.set_border_width_all(3)
		style.shadow_color = Color(1.0, 0.25, 0.2, 0.35)
		style.shadow_size = 4
	elif slot.is_ready:
		style.bg_color = Color(base_color.r, base_color.g, base_color.b, 0.22)
		style.border_color = base_color.lightened(0.32)
		style.set_border_width_all(5)
		style.shadow_color = Color(base_color.r, base_color.g, base_color.b, 0.85)
		style.shadow_size = 9
	elif slot.has_selected:
		style.bg_color = Color(base_color.r, base_color.g, base_color.b, 0.15)
		style.border_color = base_color.lightened(0.25)
		style.set_border_width_all(4)
		style.shadow_color = Color(base_color.r, base_color.g, base_color.b, 0.7)
		style.shadow_size = 8
	else:
		style.bg_color = Color(base_color.r, base_color.g, base_color.b, 0.04)
		style.border_color = base_color
		style.set_border_width_all(3)
		style.shadow_color = Color(base_color.r, base_color.g, base_color.b, 0.55)
		style.shadow_size = 6
	slot.cursor.add_theme_stylebox_override("panel", style)
	if slot.cursor_tag:
		var prefix := "COM" if (is_vs_com and slot_idx == 1) else ("P%d" % slot.player_num)
		slot.cursor_tag.text = "%s!" % prefix if slot.is_disconnected else ("%s✓" % prefix if slot.is_ready else prefix)

func _navigate_grid(curr: int, dir: Vector2i) -> int:
	if dir.y > 0:
		return (curr + 4) if curr < 4 else (curr - 4)
	elif dir.y < 0:
		return (curr - 4) if curr >= 4 else (curr + 4)
	elif dir.x > 0:
		return (curr - 3) if (curr % 4 == 3) else (curr + 1)
	elif dir.x < 0:
		return (curr + 3) if (curr % 4 == 0) else (curr - 1)
	return curr

func _update_cursor_position(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	var slot := slots[slot_idx]
	if not slot.is_joined or slot.cursor == null or not slot.cursor.visible:
		return

	if slot.cursor_idx >= 0 and slot.cursor_idx < slot_nodes.size():
		var target_node := slot_nodes[slot.cursor_idx]
		var offset := slot_idx * 2
		slot.cursor.global_position = target_node.global_position - Vector2(3 + offset, 3 + offset)
		slot.cursor.size = target_node.size + Vector2(6 + offset * 2, 6 + offset * 2)

func _update_all_cursors() -> void:
	for i in range(slots.size()):
		_update_cursor_position(i)

func _update_status_banner() -> void:
	if is_vs_com:
		var p1 := slots[0]
		if p1.is_joined and p1.is_disconnected:
			var disc_banner := tr("CS_STATUS_DISCONNECTED")
			match_status_lbl.text = ("P1 CONTROLLER DISCONNECTED - RECONNECT CONTROLLER") if disc_banner == "CS_STATUS_DISCONNECTED" else (disc_banner % 1)
			match_status_lbl.modulate = Color(1.0, 0.35, 0.25)
			return
		match _vs_com_step:
			VsComStep.WAIT_P1_JOIN:
				match_status_lbl.text = "PLAYER 1: PRESS START / JOIN TO ENTER BATTLE VS COM"
				match_status_lbl.modulate = Color(1.0, 0.85, 0.35)
			VsComStep.P1_SELECT_CHAR:
				match_status_lbl.text = "STEP 1/3 — PLAYER 1: SELECT YOUR FIGHTER"
				match_status_lbl.modulate = Color(0.2, 0.88, 1.0)
			VsComStep.COM_SELECT_CHAR:
				match_status_lbl.text = "STEP 2/3 — SELECT COM OPPONENT  (OR PRESS [R / Y] FOR RANDOM)"
				match_status_lbl.modulate = Color(1.0, 0.68, 0.28)
			VsComStep.SELECT_DIFFICULTY:
				match_status_lbl.text = "STEP 3/3 — SELECT COM DIFFICULTY (EASY / NORMAL / HARD)"
				match_status_lbl.modulate = Color(1.0, 0.88, 0.35)
		return

	var joined_count := 0
	var ready_count := 0
	var disconnected_player := -1
	for s in slots:
		if s.is_joined:
			joined_count += 1
			if s.is_disconnected and disconnected_player == -1:
				disconnected_player = s.player_num
			if s.is_ready:
				ready_count += 1

	if disconnected_player != -1:
		var disc_banner := tr("CS_STATUS_DISCONNECTED")
		if disc_banner == "CS_STATUS_DISCONNECTED":
			match_status_lbl.text = "P%d CONTROLLER DISCONNECTED - RECONNECT CONTROLLER" % disconnected_player
		else:
			match_status_lbl.text = disc_banner % disconnected_player
		match_status_lbl.modulate = Color(1.0, 0.35, 0.25)
	elif joined_count == 0:
		match_status_lbl.text = tr("CS_STATUS_NO_PLAYERS")
		match_status_lbl.modulate = Color(1.0, 0.85, 0.35)
	elif joined_count == 1:
		match_status_lbl.text = tr("CS_STATUS_ONE_PLAYER")
		match_status_lbl.modulate = Color(1.0, 0.75, 0.3)
	elif ready_count < joined_count:
		match_status_lbl.text = tr("CS_STATUS_READY_COUNT") % [ready_count, joined_count]
		match_status_lbl.modulate = Color(0.3, 0.9, 1.0)
	else:
		match_status_lbl.text = tr("CS_STATUS_ALL_READY")
		match_status_lbl.modulate = Color(0.2, 1.0, 0.4)

func _check_all_ready() -> void:
	if is_vs_com or transition_started:
		return
	_update_status_banner()
	var joined_count := 0
	var ready_count := 0
	var has_disconnected := false
	var ready_players: Array[Dictionary] = []

	for s in slots:
		if s.is_joined:
			joined_count += 1
			if s.is_disconnected:
				has_disconnected = true
			if s.is_ready:
				ready_count += 1
				ready_players.append({
					"player_id": s.player_num,
					"is_joined": s.is_joined,
					"is_ready": s.is_ready,
					"device_type": s.device_type,
					"device_id": s.device_id,
					"character": CHARACTERS[s.cursor_idx]["id"],
					"color": PLAYER_COLORS[s.player_num - 1]
				})

	if not has_disconnected and joined_count >= 2 and ready_count == joined_count:
		transition_started = true
		transition_generation += 1
		var generation := transition_generation
		match_status_lbl.text = tr("CS_STATUS_PREPARE_BATTLE")
		match_status_lbl.modulate = Color(1.0, 0.2, 0.2)

		var tween := create_tween()
		tween.tween_property(match_status_lbl, "scale", Vector2(1.2, 1.2), 0.2)
		tween.tween_property(match_status_lbl, "scale", Vector2(1.0, 1.0), 0.2)

		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree() or not transition_started or generation != transition_generation:
			return
		var current_joined_count := 0
		var still_disconnected := false
		ready_players.clear()
		for s in slots:
			if s.is_joined:
				current_joined_count += 1
				if s.is_disconnected:
					still_disconnected = true
				if s.is_ready:
					ready_players.append({
						"player_id": s.player_num,
						"is_joined": s.is_joined,
						"is_ready": s.is_ready,
						"device_type": s.device_type,
						"device_id": s.device_id,
						"character": CHARACTERS[s.cursor_idx]["id"],
						"color": PLAYER_COLORS[s.player_num - 1]
					})
		if still_disconnected or current_joined_count < 2 or ready_players.size() != current_joined_count:
			transition_started = false
			_update_status_banner()
			return
		if not GameManager.start_pvp_multi(ready_players):
			transition_started = false
			_update_status_banner()
			return
		GameManager.go_to_stage_select()

func _show_warning(msg: String) -> void:
	if warning_tween and warning_tween.is_valid():
		warning_tween.kill()

	match_status_lbl.text = msg
	match_status_lbl.modulate = Color(1.0, 0.25, 0.25)

	warning_tween = create_tween()
	warning_tween.tween_property(match_status_lbl, "scale", Vector2(1.15, 1.15), 0.1)
	warning_tween.tween_property(match_status_lbl, "scale", Vector2(1.0, 1.0), 0.1)
	warning_tween.tween_interval(1.2)
	warning_tween.tween_callback(func():
		_update_status_banner()
	)

func _on_slot_gui_input(event: InputEvent, idx: int) -> void:
	if transition_started:
		return

	if is_vs_com:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _vs_com_step == VsComStep.WAIT_P1_JOIN:
				_join_player(0, "keyboard_wasd", -1, idx)
			elif _vs_com_step == VsComStep.P1_SELECT_CHAR:
				slots[0].cursor_idx = idx
				slots[0].card.update_character(CHARACTERS[idx])
				_update_cursor_position(0)
				_lock_vs_com_p1_character()
			elif _vs_com_step == VsComStep.COM_SELECT_CHAR:
				slots[1].cursor_idx = idx
				slots[1].card.set_com_card("AI OPPONENT", CHARACTERS[idx], PlayerCard.SlotState.SELECTING, "SELECT COM FIGHTER...")
				_update_cursor_position(1)
				_lock_vs_com_opponent_and_open_difficulty()
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var slot_idx := _find_slot_by_device("keyboard_wasd", -1)
			if slot_idx == -1:
				var empty_idx := _find_first_empty_slot()
				if empty_idx != -1:
					_join_player(empty_idx, "keyboard_wasd", -1, idx)
			else:
				var slot := slots[slot_idx]
				if not slot.is_ready:
					if not slot.has_selected:
						slot.cursor_idx = idx
						slot.card.update_character(CHARACTERS[idx])
						_update_cursor_position(slot_idx)
						_try_select_character(slot_idx)
					elif slot.cursor_idx == idx:
						_try_ready_slot(slot_idx)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			var slot_idx := _find_slot_by_device("keyboard_arrows", -1)
			if slot_idx == -1:
				var empty_idx := _find_first_empty_slot()
				if empty_idx != -1:
					_join_player(empty_idx, "keyboard_arrows", -1, idx)
			else:
				var slot := slots[slot_idx]
				if not slot.is_ready:
					if not slot.has_selected:
						slot.cursor_idx = idx
						slot.card.update_character(CHARACTERS[idx])
						_update_cursor_position(slot_idx)
						_try_select_character(slot_idx)
					elif slot.cursor_idx == idx:
						_try_ready_slot(slot_idx)
