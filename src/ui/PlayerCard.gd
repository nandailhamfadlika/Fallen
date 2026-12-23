class_name PlayerCard
extends Panel

## Reusable Player Card for Character Select Lobby (Supports P1, P2, P3, P4, and COM)
## States: NOT_JOINED, SELECTING, CHARACTER_SELECTED, READY (+ disconnected overlay state)

const CharacterPreviewSpriteScript = preload("res://src/ui/CharacterPreviewSprite.gd")

enum SlotState {
	NOT_JOINED,
	SELECTING,
	CHARACTER_SELECTED,
	READY
}

@export var player_num: int = 1
@export var player_color: Color = Color(0.2, 0.85, 1.0)
@export var default_join_text: String = "PRESS START TO JOIN"

var slot_state: SlotState = SlotState.NOT_JOINED
var is_joined: bool = false
var is_ready: bool = false
var is_disconnected: bool = false
var is_com_slot: bool = false
var is_com_standby: bool = false
var custom_status_text: String = ""
var current_device_label: String = ""
var current_char_data: Dictionary = {}

@onready var unjoined_box: Control = $UnjoinedBox
@onready var unjoined_prompt: Label = $UnjoinedBox/PromptLabel
@onready var unjoined_title: Label = $UnjoinedBox/TitleLabel
@onready var unjoined_sub: Label = $UnjoinedBox/SubLabel

@onready var joined_box: Control = $JoinedBox
@onready var p_badge: Label = $JoinedBox/Header/BadgeLabel
@onready var device_lbl: Label = $JoinedBox/Header/DeviceLabel
@onready var char_sprite: TextureRect = $JoinedBox/CharSprite
@onready var name_lbl: Label = $JoinedBox/NameLabel
@onready var char_title_lbl: Label = get_node_or_null("JoinedBox/CharTitleLabel")
@onready var status_lbl: Label = $JoinedBox/StatusLabel

var idle_preview: Control = null
var pulse_tween: Tween
var character_tween: Tween
var transition_tween: Tween
var _base_style: StyleBoxFlat
var _standby_prompt_text: String = ""
var _standby_sub_text: String = ""

func _ready() -> void:
	var existing_style := get_theme_stylebox("panel")
	if existing_style is StyleBoxFlat:
		_base_style = existing_style.duplicate() as StyleBoxFlat
	_ensure_idle_preview()
	_apply_card_theme()
	set_unjoined()

func _ensure_idle_preview() -> void:
	if idle_preview and is_instance_valid(idle_preview):
		return
	if not char_sprite:
		return
	# Hide static TextureRect fallback pixel while preserving its rect & node path for animated preview
	char_sprite.self_modulate = Color(1.0, 1.0, 1.0, 0.0)
	idle_preview = CharacterPreviewSpriteScript.new()
	idle_preview.name = "AnimatedIdlePreview"
	idle_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	char_sprite.add_child(idle_preview)

func _faces_left() -> bool:
	return (player_num % 2) == 0

func _apply_card_theme() -> void:
	var style: StyleBoxFlat = _base_style.duplicate() if _base_style else (get_theme_stylebox("panel").duplicate() as StyleBoxFlat)
	if not style:
		return

	if is_disconnected and is_joined:
		style.bg_color = Color(0.11, 0.03, 0.03, 0.96)
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = Color(1.0, 0.3, 0.22, 0.95)
		style.shadow_color = Color(1.0, 0.22, 0.16, 0.45)
		style.shadow_size = 11
	else:
		match slot_state:
			SlotState.NOT_JOINED:
				style.bg_color = Color(0.02, 0.025, 0.05, 0.84)
				style.border_width_left = 2
				style.border_width_top = 2
				style.border_width_right = 2
				style.border_width_bottom = 2
				style.border_color = Color(player_color.r, player_color.g, player_color.b, 0.38)
				style.shadow_color = Color(0, 0, 0, 0.55)
				style.shadow_size = 5
			SlotState.SELECTING:
				style.bg_color = Color(0.025, 0.035, 0.065, 0.96)
				style.border_width_left = 3
				style.border_width_top = 3
				style.border_width_right = 3
				style.border_width_bottom = 3
				style.border_color = Color(player_color.r, player_color.g, player_color.b, 0.9)
				style.shadow_color = Color(player_color.r, player_color.g, player_color.b, 0.32)
				style.shadow_size = 8
			SlotState.CHARACTER_SELECTED:
				style.bg_color = Color(
					lerpf(0.025, player_color.r, 0.11),
					lerpf(0.035, player_color.g, 0.11),
					lerpf(0.065, player_color.b, 0.11),
					0.97
				)
				style.border_width_left = 4
				style.border_width_top = 4
				style.border_width_right = 4
				style.border_width_bottom = 4
				style.border_color = player_color.lightened(0.18)
				style.shadow_color = Color(player_color.r, player_color.g, player_color.b, 0.58)
				style.shadow_size = 12
			SlotState.READY:
				style.bg_color = Color(0.03, 0.09, 0.05, 0.98)
				style.border_width_left = 4
				style.border_width_top = 4
				style.border_width_right = 4
				style.border_width_bottom = 4
				style.border_color = Color(0.25, 1.0, 0.48, 1.0)
				style.shadow_color = Color(0.2, 0.95, 0.45, 0.52)
				style.shadow_size = 14

	add_theme_stylebox_override("panel", style)

func set_unjoined() -> void:
	slot_state = SlotState.NOT_JOINED
	is_joined = false
	is_ready = false
	is_disconnected = false
	is_com_slot = false
	is_com_standby = false
	custom_status_text = ""
	current_device_label = ""
	current_char_data = {}
	_standby_prompt_text = ""
	_standby_sub_text = ""
	_ensure_idle_preview()
	if idle_preview:
		idle_preview.set_character("", player_color, _faces_left())
	_apply_card_theme()
	unjoined_box.visible = true
	joined_box.visible = false
	unjoined_title.text = "%s %d" % [tr("CS_PLAYER"), player_num]
	unjoined_title.modulate = player_color

	var prompt_tr := tr("CS_PRESS_START_JOIN")
	unjoined_prompt.text = prompt_tr if prompt_tr != "CS_PRESS_START_JOIN" else default_join_text

	if unjoined_sub != null:
		unjoined_sub.text = "[F / SPACE] • [H / ENTER] • [A / START]"

	_start_unjoined_pulse()

func set_com_standby(prompt_text: String = "WAITING FOR PLAYER 1...", sub_text: String = "AI OPPONENT") -> void:
	slot_state = SlotState.NOT_JOINED
	is_joined = false
	is_ready = false
	is_disconnected = false
	is_com_slot = true
	is_com_standby = true
	custom_status_text = ""
	current_device_label = sub_text
	current_char_data = {}
	_standby_prompt_text = prompt_text
	_standby_sub_text = sub_text
	_ensure_idle_preview()
	if idle_preview:
		idle_preview.set_character("", player_color, _faces_left())
	_apply_card_theme()
	unjoined_box.visible = true
	joined_box.visible = false
	unjoined_title.text = "COM"
	unjoined_title.modulate = player_color
	unjoined_prompt.text = prompt_text
	if unjoined_sub != null:
		unjoined_sub.text = sub_text
	_start_unjoined_pulse()

func set_unjoined_custom(title_text: String, prompt_text: String, sub_text: String = "") -> void:
	set_unjoined()
	if title_text != "":
		unjoined_title.text = title_text
	if prompt_text != "":
		unjoined_prompt.text = prompt_text
	if sub_text != "" and unjoined_sub != null:
		unjoined_sub.text = sub_text

func set_joined(dev_name: String, initial_char: Dictionary) -> void:
	_ensure_idle_preview()
	slot_state = SlotState.SELECTING
	is_joined = true
	is_ready = false
	is_disconnected = false
	is_com_slot = false
	is_com_standby = false
	custom_status_text = ""
	current_device_label = dev_name
	unjoined_box.visible = false
	joined_box.visible = true

	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	_apply_card_theme()

	p_badge.text = "%s %d" % [tr("CS_PLAYER"), player_num]
	p_badge.modulate = player_color
	device_lbl.text = dev_name
	device_lbl.modulate = Color(0.75, 0.82, 0.92)

	update_character(initial_char)

func set_com_card(dev_name: String, char_data: Dictionary, state: SlotState, status_override: String = "") -> void:
	if state == SlotState.NOT_JOINED:
		set_com_standby(status_override if not status_override.is_empty() else "WAITING FOR PLAYER 1...", dev_name)
		return
	_ensure_idle_preview()
	slot_state = state
	is_joined = true
	is_ready = (state == SlotState.READY)
	is_disconnected = false
	is_com_slot = true
	is_com_standby = false
	custom_status_text = status_override
	current_device_label = dev_name
	unjoined_box.visible = false
	joined_box.visible = true

	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	_apply_card_theme()

	p_badge.text = "COM"
	p_badge.modulate = player_color
	device_lbl.text = dev_name
	device_lbl.modulate = Color(1.0, 0.78, 0.45)

	update_character(char_data)

func set_selection_state(new_state: SlotState) -> void:
	slot_state = new_state
	is_joined = (new_state != SlotState.NOT_JOINED)
	is_ready = (new_state == SlotState.READY)
	_apply_card_theme()
	update_character(current_char_data)
	if new_state == SlotState.CHARACTER_SELECTED or new_state == SlotState.READY:
		var tw := create_tween()
		tw.tween_property(status_lbl, "scale", Vector2(1.14, 1.14), 0.1)
		tw.tween_property(status_lbl, "scale", Vector2(1.0, 1.0), 0.1)

func set_disconnected_state(disconnected: bool) -> void:
	is_disconnected = disconnected
	if not is_joined:
		return
	if disconnected:
		device_lbl.text = "%s (OFFLINE)" % current_device_label
		device_lbl.modulate = Color(1.0, 0.4, 0.32)
	else:
		device_lbl.text = current_device_label
		device_lbl.modulate = Color(0.75, 0.82, 0.92)
	_apply_card_theme()
	update_character(current_char_data)

func play_join_transition() -> void:
	if transition_tween and transition_tween.is_valid():
		transition_tween.kill()
	visible = true
	pivot_offset = size * 0.5
	modulate.a = 0.0
	scale = Vector2(0.96, 0.96)
	transition_tween = create_tween().set_parallel(true)
	transition_tween.tween_property(self, "modulate:a", 1.0, 0.22)
	transition_tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func play_leave_transition() -> void:
	if transition_tween and transition_tween.is_valid():
		transition_tween.kill()
	visible = true
	pivot_offset = size * 0.5
	modulate.a = 0.65
	scale = Vector2(0.97, 0.97)
	transition_tween = create_tween().set_parallel(true)
	transition_tween.tween_property(self, "modulate:a", 1.0, 0.18)
	transition_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _resolve_character_title(char_data: Dictionary) -> String:
	var cid := str(char_data.get("id", ""))
	if not cid.is_empty():
		var lm := get_node_or_null("/root/LocalizationManager")
		if lm and lm.has_method("get_character_title"):
			var localized_title := str(lm.call("get_character_title", cid))
			if not localized_title.is_empty() and not localized_title.begins_with("CHAR_"):
				return localized_title
	return str(char_data.get("title", ""))

func update_character(char_data: Dictionary) -> void:
	_ensure_idle_preview()
	var prev_id := str(current_char_data.get("id", ""))
	var next_id := str(char_data.get("id", ""))
	var character_changed: bool = (prev_id != next_id) and not next_id.is_empty()
	current_char_data = char_data
	if char_data.is_empty():
		return
	var is_locked: bool = char_data.get("locked", false)
	var accent: Color = char_data.get("color", player_color)

	if ResourceLoader.exists(char_data.get("portrait", "")):
		char_sprite.texture = load(char_data["portrait"])
	elif ResourceLoader.exists(char_data.get("preview", "")):
		char_sprite.texture = load(char_data["preview"])

	if idle_preview:
		idle_preview.set_character(next_id, accent, _faces_left())

	if char_title_lbl:
		char_title_lbl.text = _resolve_character_title(char_data)

	if character_changed:
		if character_tween and character_tween.is_valid():
			character_tween.kill()
		char_sprite.pivot_offset = char_sprite.size * 0.5
		char_sprite.scale = Vector2(0.92, 0.92)
		char_sprite.modulate = Color(1.0, 1.0, 1.0, 0.82)
		character_tween = create_tween().set_parallel(true)
		character_tween.tween_property(char_sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		character_tween.tween_property(char_sprite, "modulate:a", 1.0, 0.16)

	if is_disconnected:
		if idle_preview:
			idle_preview.set_sprite_tint(Color(0.55, 0.55, 0.6, 0.78))
		name_lbl.text = char_data.get("name", "")
		name_lbl.modulate = Color(0.85, 0.65, 0.65)
		if char_title_lbl:
			char_title_lbl.modulate = Color(0.65, 0.55, 0.55, 0.85)
		var disc_tr := tr("CS_DISCONNECTED")
		status_lbl.text = disc_tr if disc_tr != "CS_DISCONNECTED" else "CONTROLLER DISCONNECTED"
		status_lbl.modulate = Color(1.0, 0.32, 0.25)
		return

	if is_locked:
		if idle_preview:
			idle_preview.set_sprite_tint(Color(0.4, 0.4, 0.45, 0.8))
		name_lbl.text = char_data.get("name", "") + " (" + tr("CS_LOCKED") + ")"
		name_lbl.modulate = Color(0.65, 0.65, 0.7)
		if char_title_lbl:
			char_title_lbl.modulate = Color(0.6, 0.6, 0.65, 0.8)
		status_lbl.text = "[" + tr("CS_LOCKED") + "]"
		status_lbl.modulate = Color(1.0, 0.35, 0.35)
		return

	if idle_preview:
		idle_preview.set_sprite_tint(Color(1.0, 1.0, 1.0, 1.0) if is_joined else Color(0.6, 0.6, 0.65, 0.72))
	name_lbl.text = char_data.get("name", "")
	name_lbl.modulate = accent if is_joined else Color(0.65, 0.65, 0.72)
	if char_title_lbl:
		char_title_lbl.modulate = Color(0.84, 0.86, 0.94, 0.95) if is_joined else Color(0.6, 0.62, 0.7, 0.75)

	if not custom_status_text.is_empty():
		status_lbl.text = custom_status_text
		match slot_state:
			SlotState.NOT_JOINED:
				status_lbl.modulate = Color(0.65, 0.7, 0.78)
			SlotState.SELECTING:
				status_lbl.modulate = Color(1.0, 0.85, 0.3)
			SlotState.CHARACTER_SELECTED:
				status_lbl.modulate = player_color.lightened(0.22)
			SlotState.READY:
				status_lbl.modulate = Color(0.25, 1.0, 0.45)
		return

	match slot_state:
		SlotState.SELECTING:
			status_lbl.text = tr("CS_CHOOSING")
			status_lbl.modulate = Color(1.0, 0.85, 0.3)
		SlotState.CHARACTER_SELECTED:
			var sel_tr := tr("CS_CHARACTER_SELECTED")
			status_lbl.text = sel_tr if sel_tr != "CS_CHARACTER_SELECTED" else "CHARACTER SELECTED"
			status_lbl.modulate = player_color.lightened(0.22)
		SlotState.READY:
			status_lbl.text = tr("CS_READY")
			status_lbl.modulate = Color(0.25, 1.0, 0.45)

func set_ready_state(ready: bool) -> void:
	set_selection_state(SlotState.READY if ready else SlotState.SELECTING)

func refresh_texts() -> void:
	if is_com_standby:
		set_com_standby(_standby_prompt_text, _standby_sub_text)
	elif is_com_slot:
		p_badge.text = "COM"
		update_character(current_char_data)
	elif not is_joined:
		set_unjoined()
	else:
		p_badge.text = "%s %d" % [tr("CS_PLAYER"), player_num]
		set_disconnected_state(is_disconnected)

func _start_unjoined_pulse() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	pulse_tween = create_tween().set_loops()
	pulse_tween.tween_property(unjoined_prompt, "modulate:a", 0.4, 0.7)
	pulse_tween.tween_property(unjoined_prompt, "modulate:a", 1.0, 0.7)
