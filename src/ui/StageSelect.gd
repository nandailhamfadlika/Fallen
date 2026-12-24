class_name StageSelect
extends Control

# Mortal Kombat Style Stage Selection Screen
const PlayerInputScript = preload("res://src/core/PlayerInput.gd")

const STAGE_OPTIONS = [
	{
		"id": "ruined_school",
		"name": "RUINED ACADEMY",
		"desc": "Collapsed stone cathedral with ancient throne & torchlit abyss",
		"preview": "res://assets/stages/ruined_school_stage.png",
		"thumb": "res://assets/ui/stages/ruined_academy_thumb.png",
		"locked": false
	},
	{
		"id": "temple_ruin",
		"name": "TEMPLE RUIN",
		"desc": "Sacred Dragon Shrine flanked by stone effigies & suspended ledges",
		"preview": "res://assets/stages/temple_ruin_stage.png",
		"thumb": "res://assets/ui/stages/temple_ruin_thumb.png",
		"locked": false
	},
	{
		"id": "mad_lab",
		"name": "MAD LAB",
		"desc": "Overgrown bio-mechanical laboratory with toxic fluid vats & gantry",
		"preview": "res://assets/stages/Mad Lab.jpg",
		"thumb": "res://assets/ui/stages/mad_lab_thumb.png",
		"locked": false
	},
	{
		"id": "magic_waterfall",
		"name": "MAGIC WATERFALL",
		"desc": "Mystical moonlit cascading falls adorned with celestial tapestries",
		"preview": "res://assets/stages/Magic Waterfall.jpg",
		"thumb": "res://assets/ui/stages/magic_waterfall_thumb.png",
		"locked": false
	},
	{
		"id": "wild_west",
		"name": "WILD WEST",
		"desc": "Sun-drenched canyon mesa suspended amidst ancient sundial relics",
		"preview": "res://assets/stages/Wild West.jpg",
		"thumb": "res://assets/ui/stages/wild_west_thumb.png",
		"locked": false
	},
	{
		"id": "heaven_secret",
		"name": "HEAVEN'S SECRET",
		"desc": "Celestial sanctuary veiled above the clouds beneath the divine bonsai",
		"preview": "res://assets/stages/Heaven secret.jpg",
		"thumb": "res://assets/ui/stages/heaven_secret_thumb.png",
		"locked": false
	},
	{
		"id": "rooftop",
		"name": "ROOFTOP BRAWL",
		"desc": "Gritty urban sunset skyline with rooftop sparring ring & punchbag",
		"preview": "res://assets/stages/Rooftop.jpg",
		"thumb": "res://assets/ui/stages/rooftop_thumb.png",
		"locked": false
	},
	{
		"id": "throne_room",
		"name": "OBSIDIAN THRONE",
		"desc": "Dark gothic cathedral & spiked obsidian throne of The First Fallen",
		"preview": "res://assets/stages/Throne Room.png",
		"thumb": "res://assets/stages/Throne Room.png",
		"locked": false
	},
	{
		"id": "grand_velvet_lounge",
		"name": "GRAND VELVET LOUNGE",
		"desc": "Five-star rooftop sky-bistro overlooking a neon-lit rainy district",
		"preview": "res://assets/stages/Grand Velvet Louge.png",
		"thumb": "res://assets/stages/Grand Velvet Louge.png",
		"locked": false
	},
	{
		"id": "random",
		"name": "RANDOM ARENA",
		"desc": "Fate decides the battlefield",
		"preview": "res://assets/stages/temple_ruin_stage.png",
		"thumb": "res://assets/ui/stages/random_stage_thumb.png",
		"locked": false
	}
]

var selected_index: int = 1 # Default to Temple Ruin
var is_locked_in: bool = false
var is_settings_open: bool = false
var transition_generation: int = 0

@onready var stage_preview: TextureRect = $TopSection/StagePanorama
@onready var stage_title_lbl: Label = $BannerContainer/StageTitle
@onready var stage_desc_lbl: Label = $BannerContainer/StageDesc
@onready var grid_container: GridContainer = $BottomSection/StoneBezel/GridContainer
@onready var p1_token: Panel = $BottomSection/StoneBezel/P1Token
@onready var status_lbl: Label = $StatusLabel
@onready var player_roster: Panel = $PlayerRoster
@onready var player_roster_badges: Array[Label] = [
	$PlayerRoster/PlayerRow/P1,
	$PlayerRoster/PlayerRow/P2,
	$PlayerRoster/PlayerRow/P3,
	$PlayerRoster/PlayerRow/P4
]

# Settings UI references
@onready var settings_btn: Button = $SettingsBtn
@onready var settings_popup: Control = $SettingsPopup
@onready var dialog_panel: PanelContainer = $SettingsPopup/DialogPanel
@onready var backdrop: ColorRect = $SettingsPopup/Backdrop

@onready var btn_99s: Button = $SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeButtons/Btn99s
@onready var btn_120s: Button = $SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeButtons/Btn120s
@onready var btn_150s: Button = $SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeButtons/Btn150s
@onready var btn_inf: Button = $SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeButtons/BtnInf

@onready var btn_stock_1: Button = $SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockButtons/BtnStock1
@onready var btn_stock_2: Button = $SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockButtons/BtnStock2
@onready var btn_stock_3: Button = $SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockButtons/BtnStock3
@onready var btn_stock_5: Button = $SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockButtons/BtnStock5

@onready var audio_settings_group: VBoxContainer = $SettingsPopup/DialogPanel/Margin/VBox/AudioSection/AudioSettingsGroup
@onready var btn_close: Button = $SettingsPopup/DialogPanel/Margin/VBox/CloseBox/BtnClose

var style_opt_active: StyleBox
var style_opt_inactive: StyleBox
var slot_nodes: Array[Control] = []
var player_input_readers: Array[Dictionary] = []
var preview_tween: Tween

func _ready() -> void:
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_bgm("main_menu", 0.4)

	# Set initial selection from GameManager
	selected_index = 1
	for i in range(STAGE_OPTIONS.size()):
		if STAGE_OPTIONS[i]["id"] == GameManager.selected_stage:
			selected_index = i
			break

	_setup_player_inputs()
	_update_player_indicators()
	_setup_slots()
	_setup_settings_popup()
	await get_tree().process_frame
	_update_display()
	_update_token_position()

func _setup_player_inputs() -> void:
	player_input_readers.clear()
	for player_data in GameManager.active_players:
		var device_type := str(player_data.get("device_type", ""))
		var device_id := int(player_data.get("device_id", -1))
		var reader: PlayerInput = PlayerInputScript.new()
		reader.player_slot = int(player_data.get("player_id", 1))
		match device_type:
			"keyboard_wasd":
				reader.device_type = reader.DeviceType.KEYBOARD_WASD
			"keyboard_arrows":
				reader.device_type = reader.DeviceType.KEYBOARD_ARROWS
			"joypad":
				if device_id < 0:
					continue
				reader.device_type = reader.DeviceType.JOYPAD
				reader.joypad_id = device_id
			_:
				continue
		reader.update()
		player_input_readers.append({"player_id": int(player_data.get("player_id", -1)), "reader": reader})

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return

	var removed_player_ids: Array[int] = []
	for i in range(GameManager.active_players.size() - 1, -1, -1):
		var player_data: Dictionary = GameManager.active_players[i]
		if str(player_data.get("device_type", "")) == "joypad" and int(player_data.get("device_id", -1)) == device:
			removed_player_ids.append(int(player_data.get("player_id", -1)))
			GameManager.active_players.remove_at(i)

	if removed_player_ids.is_empty():
		return
	_update_player_indicators()

	# Remove only readers belonging to the disconnected controller's roster entry.
	for i in range(player_input_readers.size() - 1, -1, -1):
		if int(player_input_readers[i].get("player_id", -1)) in removed_player_ids:
			player_input_readers.remove_at(i)

	if GameManager.active_players.size() < 2:
		# Invalidate any delayed launch already waiting in _confirm_selection().
		transition_generation += 1
		is_locked_in = false
		status_lbl.text = "AT LEAST 2 PLAYERS MUST REMAIN CONNECTED. RETURN TO CHARACTER SELECT."
		status_lbl.modulate = Color(1.0, 0.35, 0.25)
	else:
		status_lbl.text = "%d PLAYERS CONNECTED - SELECT AN ARENA" % GameManager.active_players.size()
		status_lbl.modulate = Color(1.0, 0.82, 0.45)

func _update_player_indicators() -> void:
	var joined_count := 0
	for player_id in range(1, player_roster_badges.size() + 1):
		var badge := player_roster_badges[player_id - 1]
		var player_data: Dictionary = {}
		for candidate in GameManager.active_players:
			if int(candidate.get("player_id", -1)) == player_id:
				player_data = candidate
				break

		badge.visible = not player_data.is_empty()
		if player_data.is_empty():
			continue

		joined_count += 1
		var device_type := str(player_data.get("device_type", ""))
		if device_type == "ai_bot":
			badge.text = "COM\n%s" % GameManager.get_difficulty_display_name(str(player_data.get("difficulty", "")))
		else:
			var device_label: String = GameManager.ensure_settings_manager().direction_label(device_type) if device_type.begins_with("keyboard_") else "PAD %d" % (int(player_data.get("device_id", -1)) + 1)
			badge.text = "P%d\n%s" % [player_id, device_label]

	player_roster.size.x = 16.0 + joined_count * 80.0

func _has_valid_pre_battle_roster() -> bool:
	if GameManager.active_players.size() < 2:
		return false
	var connected_joypads := Input.get_connected_joypads()
	for player_data in GameManager.active_players:
		if str(player_data.get("device_type", "")) == "joypad":
			if not connected_joypads.has(int(player_data.get("device_id", -1))):
				return false
	return true

func _process(_delta: float) -> void:
	if is_locked_in or is_settings_open:
		return

	for player_entry in player_input_readers:
		var reader: PlayerInput = player_entry["reader"]
		reader.update()

	# All joined players may control the existing shared stage selector.
	# Process at most one action per frame so simultaneous devices cannot double-step it.
	for player_entry in player_input_readers:
		var reader: PlayerInput = player_entry["reader"]

		var move_delta := 0
		if reader.left_just_pressed:
			move_delta = -1
		elif reader.right_just_pressed:
			move_delta = 1
		elif reader.up_just_pressed:
			move_delta = -grid_container.columns
		elif reader.down_just_pressed:
			move_delta = grid_container.columns

		if move_delta != 0:
			_move_selection(move_delta)
			return
		if reader.confirm_just_pressed:
			_confirm_selection()
			return

func _setup_settings_popup() -> void:
	if not settings_popup:
		return
	settings_popup.visible = false

	# Cache styles from buttons
	if btn_99s.has_theme_stylebox_override("normal"):
		style_opt_active = btn_99s.get_theme_stylebox("normal")
	if btn_120s.has_theme_stylebox_override("normal"):
		style_opt_inactive = btn_120s.get_theme_stylebox("normal")

	settings_btn.pressed.connect(_open_settings_popup)
	btn_99s.pressed.connect(func(): _on_select_time(99))
	btn_120s.pressed.connect(func(): _on_select_time(120))
	btn_150s.pressed.connect(func(): _on_select_time(150))
	btn_inf.pressed.connect(func(): _on_select_time(-1))

	btn_stock_1.pressed.connect(func(): _on_select_stock(1))
	btn_stock_2.pressed.connect(func(): _on_select_stock(2))
	btn_stock_3.pressed.connect(func(): _on_select_stock(3))
	btn_stock_5.pressed.connect(func(): _on_select_stock(5))

	btn_close.pressed.connect(_close_settings_popup)

	# Click outside dialog to dismiss
	backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_close_settings_popup()
	)

	# Setup gamepad/keyboard focus navigation
	# Row 1: Stock buttons
	btn_stock_1.focus_neighbor_right = btn_stock_2.get_path()
	btn_stock_2.focus_neighbor_left = btn_stock_1.get_path()
	btn_stock_2.focus_neighbor_right = btn_stock_3.get_path()
	btn_stock_3.focus_neighbor_left = btn_stock_2.get_path()
	btn_stock_3.focus_neighbor_right = btn_stock_5.get_path()
	btn_stock_5.focus_neighbor_left = btn_stock_3.get_path()

	btn_stock_1.focus_neighbor_bottom = btn_99s.get_path()
	btn_stock_2.focus_neighbor_bottom = btn_120s.get_path()
	btn_stock_3.focus_neighbor_bottom = btn_150s.get_path()
	btn_stock_5.focus_neighbor_bottom = btn_inf.get_path()

	# Row 2: Time buttons
	btn_99s.focus_neighbor_top = btn_stock_1.get_path()
	btn_120s.focus_neighbor_top = btn_stock_2.get_path()
	btn_150s.focus_neighbor_top = btn_stock_3.get_path()
	btn_inf.focus_neighbor_top = btn_stock_5.get_path()

	btn_99s.focus_neighbor_right = btn_120s.get_path()
	btn_120s.focus_neighbor_left = btn_99s.get_path()
	btn_120s.focus_neighbor_right = btn_150s.get_path()
	btn_150s.focus_neighbor_left = btn_120s.get_path()
	btn_150s.focus_neighbor_right = btn_inf.get_path()
	btn_inf.focus_neighbor_left = btn_150s.get_path()

	btn_99s.focus_neighbor_bottom = btn_close.get_path()
	btn_120s.focus_neighbor_bottom = btn_close.get_path()
	btn_150s.focus_neighbor_bottom = btn_close.get_path()
	btn_inf.focus_neighbor_bottom = btn_close.get_path()

	# Row 3: Close button
	btn_close.focus_neighbor_top = btn_120s.get_path()

	if audio_settings_group:
		var first_slider: Control = audio_settings_group.get_first_focusable()
		var last_slider: Control = audio_settings_group.get_last_focusable()
		if first_slider and last_slider:
			btn_99s.focus_neighbor_bottom = first_slider.get_path()
			btn_120s.focus_neighbor_bottom = first_slider.get_path()
			btn_150s.focus_neighbor_bottom = first_slider.get_path()
			btn_inf.focus_neighbor_bottom = first_slider.get_path()
			first_slider.focus_neighbor_top = btn_120s.get_path()
			last_slider.focus_neighbor_bottom = btn_close.get_path()
			btn_close.focus_neighbor_top = last_slider.get_path()

	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.wire_button_sfx(settings_btn, "", true)
		for btn in [btn_99s, btn_120s, btn_150s, btn_inf, btn_stock_1, btn_stock_2, btn_stock_3, btn_stock_5]:
			am.wire_button_sfx(btn, "confirm", true)
		am.wire_button_sfx(btn_close, "", true)

	var lm := get_node_or_null("/root/LocalizationManager")
	if lm and lm.has_signal("locale_changed"):
		lm.locale_changed.connect(func(_l: String): _update_localized_ui())
	_update_localized_ui()

	_update_settings_ui()

func _update_localized_ui() -> void:
	var header_lbl := get_node_or_null("HeaderContainer/HeaderLabel") as Label
	if header_lbl:
		header_lbl.text = tr("SS_HEADER")
	if settings_btn:
		settings_btn.text = "⚙ " + tr("SS_SETTINGS_BTN")
	if btn_close:
		btn_close.text = tr("UI_CONFIRM") + " & " + tr("UI_CLOSE") + " [ESC]"
	var dialog_title := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/HeaderBox/Title") as Label
	if dialog_title:
		dialog_title.text = "⚔ " + tr("SS_MODAL_TITLE") + " ⚔"
	var stock_title := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockSectionTitle") as Label
	if stock_title:
		stock_title.text = tr("SS_STOCK_LABEL").to_upper()
	var stock_desc := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/StockSection/StockRuleDesc") as Label
	if stock_desc:
		stock_desc.text = tr("SS_STOCK_DESC")
	var time_title := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeSectionTitle") as Label
	if time_title:
		time_title.text = tr("SS_TIMER_LABEL").to_upper()
	var time_desc := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/TimeSection/TimeRuleDesc") as Label
	if time_desc:
		time_desc.text = tr("SS_TIMER_DESC")
	var audio_sec_title := get_node_or_null("SettingsPopup/DialogPanel/Margin/VBox/AudioSection/AudioSectionTitle") as Label
	if audio_sec_title:
		audio_sec_title.text = tr("OPT_SECTION_AUDIO") + " & " + tr("OPT_SECTION_LANGUAGE")
	_update_display()
	_update_settings_ui()

func _setup_slots() -> void:
	slot_nodes.clear()
	var children = grid_container.get_children()
	for i in range(children.size()):
		var slot = children[i] as Control
		slot_nodes.append(slot)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		if i < STAGE_OPTIONS.size() and slot is TextureRect:
			var thumb_path := str(STAGE_OPTIONS[i].get("thumb", ""))
			if not thumb_path.is_empty() and ResourceLoader.exists(thumb_path):
				(slot as TextureRect).texture = load(thumb_path)
				(slot as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				(slot as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var idx = i
		slot.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and not is_locked_in:
				if idx < STAGE_OPTIONS.size() and not STAGE_OPTIONS[idx]["locked"]:
					if selected_index != idx:
						var am := get_node_or_null("/root/AudioManager")
						if am:
							am.play_sfx("select")
					selected_index = idx
					_update_display()
					_update_token_position()
					if event.double_click:
						_confirm_selection()
		)

func _unhandled_input(event: InputEvent) -> void:
	if is_settings_open:
		if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_T)):
			_close_settings_popup()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_T:
			_open_settings_popup()
			get_viewport().set_input_as_handled()
			return

	if is_locked_in:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_LEFT:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
				return
			KEY_RIGHT:
				_move_selection(1)
				get_viewport().set_input_as_handled()
				return
			KEY_UP:
				_move_selection(-grid_container.columns)
				get_viewport().set_input_as_handled()
				return
			KEY_DOWN:
				_move_selection(grid_container.columns)
				get_viewport().set_input_as_handled()
				return
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_selection()
				get_viewport().set_input_as_handled()
				return

	if event.is_action_pressed("pause") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		var am := get_node_or_null("/root/AudioManager")
		if am:
			am.play_sfx("back")
		GameManager.go_to_character_select()

func _open_settings_popup() -> void:
	if is_locked_in or is_settings_open or not settings_popup:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
		am.suppress_select_for(80)
	is_settings_open = true
	settings_popup.visible = true
	if audio_settings_group:
		audio_settings_group.refresh()
	_update_settings_ui()

	dialog_panel.pivot_offset = dialog_panel.size / 2.0
	dialog_panel.scale = Vector2(0.92, 0.92)
	dialog_panel.modulate.a = 0.0

	var tween = create_tween().set_parallel(true)
	tween.tween_property(dialog_panel, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(dialog_panel, "modulate:a", 1.0, 0.15)

	# Focus current selected time
	if GameManager.round_time_limit == 120:
		btn_120s.grab_focus()
	elif GameManager.round_time_limit == 150:
		btn_150s.grab_focus()
	elif GameManager.round_time_limit <= 0:
		btn_inf.grab_focus()
	else:
		btn_99s.grab_focus()

func _close_settings_popup() -> void:
	if not is_settings_open:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("back")
	is_settings_open = false
	# Consume held menu buttons before the shared arena selector resumes.
	for entry in player_input_readers:
		entry["reader"].update()
	var tween = create_tween()
	tween.tween_property(dialog_panel, "modulate:a", 0.0, 0.1)
	await tween.finished
	if not is_settings_open and settings_popup:
		settings_popup.visible = false

func _on_select_time(seconds: int) -> void:
	GameManager.set_time_limit(seconds)
	_update_settings_ui()
	
	var btn: Button = null
	if seconds == 99: btn = btn_99s
	elif seconds == 120: btn = btn_120s
	elif seconds == 150: btn = btn_150s
	elif seconds <= 0: btn = btn_inf
	if btn:
		btn.pivot_offset = btn.size / 2.0
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.07)
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)

func _on_select_stock(stocks: int) -> void:
	GameManager.set_stocks(stocks)
	_update_settings_ui()

	var btn: Button = null
	if stocks == 1: btn = btn_stock_1
	elif stocks == 2: btn = btn_stock_2
	elif stocks == 3: btn = btn_stock_3
	elif stocks == 5: btn = btn_stock_5
	if btn:
		btn.pivot_offset = btn.size / 2.0
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.07)
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)

func _update_settings_ui() -> void:
	var limit = GameManager.round_time_limit
	var stocks = GameManager.round_stocks
	var time_str = "∞" if limit <= 0 else "%ds" % limit
	if settings_btn:
		settings_btn.text = "⚙ SETTINGS [T] (%s | %d Souls)" % [time_str, stocks]

	var time_buttons_map = {
		99: btn_99s,
		120: btn_120s,
		150: btn_150s,
		-1: btn_inf
	}

	for time_val in time_buttons_map:
		var btn = time_buttons_map[time_val] as Button
		if not btn:
			continue
		var is_selected = (time_val == limit) or (time_val == -1 and limit <= 0)
		if is_selected:
			if style_opt_active:
				btn.add_theme_stylebox_override("normal", style_opt_active)
			btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
			btn.text = "✔ " + ("∞" if time_val <= 0 else "%ds" % time_val)
		else:
			if style_opt_inactive:
				btn.add_theme_stylebox_override("normal", style_opt_inactive)
			btn.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
			btn.text = "∞ INFINITY" if time_val <= 0 else "%ds" % time_val

	var stock_buttons_map = {
		1: btn_stock_1,
		2: btn_stock_2,
		3: btn_stock_3,
		5: btn_stock_5
	}

	for s_val in stock_buttons_map:
		var btn = stock_buttons_map[s_val] as Button
		if not btn:
			continue
		var is_selected = (s_val == stocks)
		var label_str = "%d SOUL" % s_val if s_val == 1 else "%d SOULS" % s_val
		if is_selected:
			if style_opt_active:
				btn.add_theme_stylebox_override("normal", style_opt_active)
			btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
			btn.text = "✔ " + label_str
		else:
			if style_opt_inactive:
				btn.add_theme_stylebox_override("normal", style_opt_inactive)
			btn.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
			btn.text = label_str

func _move_selection(dir: int) -> void:
	var total_selectable = STAGE_OPTIONS.size()
	if abs(dir) == 1:
		selected_index = (selected_index + dir + total_selectable) % total_selectable
	else:
		var columns := grid_container.columns
		var rows := ceili(float(total_selectable) / columns)
		var row := floori(float(selected_index) / columns)
		var next_row := posmod(row + signi(dir), rows)
		selected_index = mini(next_row * columns + selected_index % columns, total_selectable - 1)
	_update_display()
	_update_token_position()
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("select")

func _update_display() -> void:
	var data = STAGE_OPTIONS[selected_index]
	var stage_id: String = data["id"]
	var lm := get_node_or_null("/root/LocalizationManager")
	if stage_id == "random":
		stage_title_lbl.text = tr("STAGE_RANDOM_NAME")
		stage_desc_lbl.text = tr("STAGE_RANDOM_DESC")
	elif lm:
		stage_title_lbl.text = lm.get_stage_name(stage_id)
		stage_desc_lbl.text = lm.get_stage_desc(stage_id)
	else:
		stage_title_lbl.text = data["name"]
		stage_desc_lbl.text = data["desc"]
	
	if ResourceLoader.exists(data["preview"]):
		var next_preview := load(data["preview"]) as Texture2D
		if next_preview and stage_preview.texture != next_preview:
			if preview_tween and preview_tween.is_valid():
				preview_tween.kill()
			stage_preview.texture = next_preview
			stage_preview.modulate.a = 0.72
			preview_tween = create_tween()
			preview_tween.tween_property(stage_preview, "modulate:a", 1.0, 0.18)
	
	# Title bump animation
	stage_title_lbl.pivot_offset = stage_title_lbl.size / 2.0
	var tween = create_tween()
	tween.tween_property(stage_title_lbl, "scale", Vector2(1.15, 1.15), 0.08)
	tween.tween_property(stage_title_lbl, "scale", Vector2(1.0, 1.0), 0.12)

func _update_token_position() -> void:
	if selected_index < slot_nodes.size():
		var target_slot = slot_nodes[selected_index]
		var target_pos = target_slot.global_position - Vector2(4, 4)
		var target_sz = target_slot.size + Vector2(8, 8)
		
		var tween = create_tween().set_parallel(true)
		tween.tween_property(p1_token, "global_position", target_pos, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(p1_token, "size", target_sz, 0.1)

func _confirm_selection() -> void:
	if is_locked_in or is_settings_open:
		return
	if not _has_valid_pre_battle_roster():
		is_locked_in = false
		status_lbl.text = "AT LEAST 2 PLAYERS MUST REMAIN CONNECTED. RETURN TO CHARACTER SELECT."
		status_lbl.modulate = Color(1.0, 0.35, 0.25)
		return

	is_locked_in = true
	transition_generation += 1
	var current_transition := transition_generation
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.play_sfx("confirm")
	var chosen_id = STAGE_OPTIONS[selected_index]["id"]
	
	if chosen_id == "random":
		var candidates: Array[String] = []
		for opt in STAGE_OPTIONS:
			if opt["id"] != "random" and not opt.get("locked", false):
				candidates.append(opt["id"])
		if candidates.size() > 0:
			chosen_id = candidates[randi() % candidates.size()]
		else:
			chosen_id = "temple_ruin"
	
	GameManager.selected_stage = chosen_id
	
	# Dramatic confirmation flash
	status_lbl.text = "ARENA CONFIRMED - ENTERING BATTLE!"
	status_lbl.modulate = Color(1.0, 0.3, 0.2)
	p1_token.modulate = Color(2.0, 1.5, 0.5) # Bright gold flash
	
	var tween = create_tween()
	tween.tween_property(status_lbl, "scale", Vector2(1.2, 1.2), 0.15)
	tween.tween_property(status_lbl, "scale", Vector2(1.0, 1.0), 0.15)
	
	await get_tree().create_timer(0.9).timeout
	if current_transition != transition_generation or not is_locked_in:
		return
	if not _has_valid_pre_battle_roster():
		is_locked_in = false
		status_lbl.text = "AT LEAST 2 PLAYERS MUST REMAIN CONNECTED. RETURN TO CHARACTER SELECT."
		status_lbl.modulate = Color(1.0, 0.35, 0.25)
		return
	GameManager.launch_match()
