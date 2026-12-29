class_name HUD
extends CanvasLayer

const OffscreenIndicatorScene = preload("res://src/ui/OffscreenIndicator.tscn")
const GEM_ACTIVE = preload("res://assets/ui/gem_active.png")
const GEM_EMPTY = preload("res://assets/ui/gem_empty.png")

const PLAYER_COLORS = [
	Color(0.2, 0.85, 1.0),   # P1 Cyan
	Color(1.0, 0.35, 0.2),   # P2 Red
	Color(0.27, 0.88, 0.36), # P3 Green
	Color(0.82, 0.38, 0.98)  # P4 Purple
]

# Player 1 UI
@onready var p1_container: Control = $P1Container
@onready var p1_bar: Control = $P1Container/P1HPBar
@onready var p1_label: Label = $P1Container/P1Header/P1NameLabel
@onready var p1_percent: Label = $P1Container/P1Header/P1HPPercent
@onready var p1_stock_container: HBoxContainer = $P1Container/P1StockContainer

# Player 2 UI
@onready var p2_container: Control = $P2Container
@onready var p2_bar: Control = $P2Container/P2HPBar
@onready var p2_label: Label = $P2Container/P2Header/P2NameLabel
@onready var p2_percent: Label = $P2Container/P2Header/P2HPPercent
@onready var p2_stock_container: HBoxContainer = $P2Container/P2StockContainer

# Player 3 UI
@onready var p3_container: Control = $P3Container
@onready var p3_bar: Control = $P3Container/P3HPBar
@onready var p3_label: Label = $P3Container/P3Header/P3NameLabel
@onready var p3_percent: Label = $P3Container/P3Header/P3HPPercent
@onready var p3_stock_container: HBoxContainer = $P3Container/P3StockContainer

# Player 4 UI
@onready var p4_container: Control = $P4Container
@onready var p4_bar: Control = $P4Container/P4HPBar
@onready var p4_label: Label = $P4Container/P4Header/P4NameLabel
@onready var p4_percent: Label = $P4Container/P4Header/P4HPPercent
@onready var p4_stock_container: HBoxContainer = $P4Container/P4StockContainer

@onready var banner_label: Label = $CenterContainer/VBoxContainer/BannerLabel
@onready var sub_banner: Label = $CenterContainer/VBoxContainer/SubBannerLabel
@onready var combo_label: Label = $ComboLabel
@onready var timer_label: Label = $TimerContainer/TimerLabel

const MetalFontHUD: FontFile = preload("res://assets/fonts/MetalMania-Regular.ttf")
const STAR_GOLD_COL: Color = Color(1.0, 0.84, 0.22, 1.0)
const STAR_WARN_COL: Color = Color(1.0, 0.56, 0.16, 1.0)
const STAR_DIM_COL: Color = Color(0.32, 0.30, 0.34, 0.55)
const STAR_DROP_COL: Color = Color(0.96, 0.22, 0.24, 1.0)

var _star_hud_panel: PanelContainer = null
var _star_hud_icons: Array[Label] = []
var _star_hud_cue: Label = null
var _star_hud_active_count: int = 3
var _star_hud_pulse_time: float = 0.0
var _star_hud_warn: bool = false
var _star_hud_visible: bool = false

var combo_count: int = 0
const COMBO_WINDOW_SECONDS := 1.2
var combo_timer: float = 0.0

var indicators: Array[Control] = []

func _ready() -> void:
	banner_label.visible = false
	sub_banner.visible = false
	combo_label.visible = false
	_build_campaign_star_hud()

func setup_multiplayer(fighters: Array, players_data: Array[Dictionary]) -> void:
	var containers = [p1_container, p2_container, p3_container, p4_container]
	var bars: Array[Control] = [p1_bar, p2_bar, p3_bar, p4_bar]
	var labels = [p1_label, p2_label, p3_label, p4_label]
	var percents = [p1_percent, p2_percent, p3_percent, p4_percent]

	# Hide all containers first
	for c in containers:
		if c: c.visible = false

	# Clear previous indicators
	for ind in indicators:
		if is_instance_valid(ind):
			ind.queue_free()
	indicators.clear()

	# Activate for each player
	for i in range(min(fighters.size(), players_data.size(), 4)):
		var fighter = fighters[i]
		var data = players_data[i]
		var p_id = data.get("player_id", i + 1)
		var p_color: Color = data.get("color", PLAYER_COLORS[i % PLAYER_COLORS.size()])

		var idx = p_id - 1
		if idx >= 0 and idx < containers.size():
			containers[idx].visible = true
			if labels[idx]:
				labels[idx].text = fighter.fighter_name.to_upper()
			if bars[idx]:
				bars[idx].call("set_accent_color", p_color)
			update_fighter_hp(p_id, fighter.current_hp, fighter.max_hp)
			if percents[idx]:
				percents[idx].add_theme_color_override("font_color", p_color.lightened(0.16))
			if labels[idx]:
				labels[idx].add_theme_color_override("font_color", p_color.lightened(0.16))

		# Initialize stock gems display
		var max_st = GameManager.round_stocks
		update_fighter_stocks(p_id, max_st, max_st)

		# Spawn offscreen indicator
		var ind = OffscreenIndicatorScene.instantiate()
		add_child(ind)
		ind.setup(fighter, p_id, p_color)
		indicators.append(ind)

# Backward compatibility
func setup_offscreen_tracker(p1_fighter: CharacterBody2D, p2_fighter: CharacterBody2D) -> void:
	setup_multiplayer([p1_fighter, p2_fighter], [
		{"player_id": 1, "color": PLAYER_COLORS[0]},
		{"player_id": 2, "color": PLAYER_COLORS[1]}
	])

func update_fighter_stocks(player_id: int, current_stocks: int, max_stocks: int) -> void:
	var stock_containers = [p1_stock_container, p2_stock_container, p3_stock_container, p4_stock_container]
	var idx = player_id - 1
	if idx < 0 or idx >= stock_containers.size():
		return
	var container = stock_containers[idx]
	if not container:
		return

	# Re-create or update icons
	for child in container.get_children():
		child.queue_free()

	for i in range(max_stocks):
		var rect = TextureRect.new()
		rect.custom_minimum_size = Vector2(22, 28)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		var is_active = (i < current_stocks)
		rect.texture = GEM_ACTIVE if is_active else GEM_EMPTY
		if not is_active:
			rect.modulate = Color(0.65, 0.65, 0.7, 0.45)
		container.add_child(rect)

func update_fighter_hp(player_id: int, cur: float, max_hp: float) -> void:
	var bars: Array[Control] = [p1_bar, p2_bar, p3_bar, p4_bar]
	var percents = [p1_percent, p2_percent, p3_percent, p4_percent]
	var idx = player_id - 1
	if idx >= 0 and idx < bars.size():
		var health_percent: float = 100.0 if max_hp <= 0.0 else (cur / max_hp) * 100.0
		if bars[idx]:
			bars[idx].call("set_health_percent", health_percent, true)
		if percents[idx]:
			percents[idx].text = "%.1f%% HP" % health_percent

func update_p1_hp(cur: float, max_hp: float) -> void:
	update_fighter_hp(1, cur, max_hp)

func update_p2_hp(cur: float, max_hp: float) -> void:
	update_fighter_hp(2, cur, max_hp)

func update_timer(seconds_left: int) -> void:
	if not timer_label:
		return
	if seconds_left < 0:
		timer_label.text = "∞"
		timer_label.modulate = Color(0.85, 0.9, 1.0)
	else:
		timer_label.text = "%02d" % seconds_left
		if seconds_left <= 10:
			timer_label.modulate = Color(1.0, 0.25, 0.25)
		elif seconds_left <= 20:
			timer_label.modulate = Color(1.0, 0.65, 0.2)
		else:
			timer_label.modulate = Color(1.0, 0.92, 0.25)

func _process(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			combo_label.visible = false
	if _star_hud_visible and _star_hud_warn and _star_hud_cue:
		_star_hud_pulse_time += delta * 6.0
		var pulse: float = 0.5 + 0.5 * sin(_star_hud_pulse_time)
		_star_hud_cue.modulate = STAR_GOLD_COL.lerp(STAR_WARN_COL, pulse)
	elif _star_hud_cue:
		_star_hud_cue.modulate = Color.WHITE

func _build_campaign_star_hud() -> void:
	if _star_hud_panel and is_instance_valid(_star_hud_panel):
		return
	var timer_container := get_node_or_null("TimerContainer") as Control
	var top_y: float = (timer_container.offset_bottom + 4.0) if timer_container else 88.0

	_star_hud_panel = PanelContainer.new()
	_star_hud_panel.name = "CampaignStarTimerPill"
	_star_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_hud_panel.anchor_left = 0.5
	_star_hud_panel.anchor_right = 0.5
	_star_hud_panel.anchor_top = 0.0
	_star_hud_panel.anchor_bottom = 0.0
	_star_hud_panel.offset_left = -74.0
	_star_hud_panel.offset_right = 74.0
	_star_hud_panel.offset_top = top_y
	_star_hud_panel.offset_bottom = top_y + 44.0
	_star_hud_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.042, 0.070, 0.88)
	sb.border_color = Color(0.86, 0.64, 0.22, 0.85)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 3.0
	_star_hud_panel.add_theme_stylebox_override("panel", sb)
	add_child(_star_hud_panel)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", -3)
	_star_hud_panel.add_child(vb)

	var stars_row := HBoxContainer.new()
	stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 6)
	vb.add_child(stars_row)

	_star_hud_icons.clear()
	for i in range(3):
		var s_lbl := Label.new()
		s_lbl.text = "★"
		s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s_lbl.custom_minimum_size = Vector2(22.0, 22.0)
		s_lbl.pivot_offset = Vector2(11.0, 11.0)
		s_lbl.add_theme_font_override("font", MetalFontHUD)
		s_lbl.add_theme_font_size_override("font_size", 22)
		s_lbl.add_theme_color_override("font_color", STAR_GOLD_COL)
		s_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.96))
		s_lbl.add_theme_constant_override("outline_size", 3)
		stars_row.add_child(s_lbl)
		_star_hud_icons.append(s_lbl)

	_star_hud_cue = Label.new()
	_star_hud_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_hud_cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_star_hud_cue.add_theme_font_override("font", MetalFontHUD)
	_star_hud_cue.add_theme_font_size_override("font_size", 12)
	_star_hud_cue.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
	_star_hud_cue.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.95))
	_star_hud_cue.add_theme_constant_override("outline_size", 2)
	vb.add_child(_star_hud_cue)

func setup_campaign_star_hud(is_boss: bool) -> void:
	_build_campaign_star_hud()
	_star_hud_active_count = 3
	_star_hud_warn = false
	_star_hud_pulse_time = 0.0
	_star_hud_visible = true
	if _star_hud_panel:
		_star_hud_panel.visible = true
	for lbl in _star_hud_icons:
		lbl.scale = Vector2.ONE
		lbl.position.y = 0.0
		lbl.add_theme_color_override("font_color", STAR_GOLD_COL)
	update_campaign_star_timer(120.0, 0.0, is_boss, false)

func hide_campaign_star_hud() -> void:
	_star_hud_visible = false
	_star_hud_warn = false
	if _star_hud_panel:
		_star_hud_panel.visible = false

func update_campaign_star_timer(time_remaining: float, elapsed_active: float, is_boss: bool, is_sudden_death: bool) -> void:
	if not _star_hud_visible or not _star_hud_panel or not _star_hud_cue:
		return
	var target_stars := 1
	var clear_fmt := tr("HUD_STAR_CLEAR")
	var clear_text := (clear_fmt % 1) if clear_fmt.contains("%d") else clear_fmt
	var cue_text := clear_text
	var warn := false

	if is_boss:
		if elapsed_active <= 120.0:
			target_stars = 3
			var left_b3 := maxi(1, int(ceil(120.0 - elapsed_active)))
			cue_text = "3★ %ds" % left_b3
			warn = (120.0 - elapsed_active) <= 10.0
		elif elapsed_active <= 170.0:
			target_stars = 2
			var left_b2 := maxi(1, int(ceil(170.0 - elapsed_active)))
			cue_text = "2★ %ds" % left_b2
			warn = (170.0 - elapsed_active) <= 10.0
		else:
			target_stars = 1
			cue_text = clear_text
	else:
		if is_sudden_death or time_remaining < 30.0:
			target_stars = 1
			cue_text = clear_text
		elif time_remaining >= 40.0:
			target_stars = 3
			cue_text = "3★ ≥ 40s"
			warn = time_remaining <= 45.0
		else:
			target_stars = 2
			cue_text = "2★ ≥ 30s"
			warn = time_remaining <= 35.0

	_star_hud_cue.text = cue_text
	_star_hud_warn = warn

	if target_stars < _star_hud_active_count:
		for idx in range(target_stars, _star_hud_active_count):
			if idx >= 0 and idx < _star_hud_icons.size():
				_animate_star_drop(_star_hud_icons[idx])
		_star_hud_active_count = target_stars
	elif target_stars > _star_hud_active_count:
		_star_hud_active_count = target_stars
		for idx in range(_star_hud_icons.size()):
			var lbl := _star_hud_icons[idx]
			lbl.scale = Vector2.ONE
			lbl.position.y = 0.0
			lbl.add_theme_color_override("font_color", STAR_GOLD_COL if idx < target_stars else STAR_DIM_COL)

func _animate_star_drop(star_lbl: Label) -> void:
	if not is_instance_valid(star_lbl):
		return
	star_lbl.add_theme_color_override("font_color", STAR_DROP_COL)
	star_lbl.scale = Vector2(1.32, 1.32)
	var base_y := star_lbl.position.y
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(star_lbl, "scale", Vector2(0.88, 0.88), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(star_lbl, "position:y", base_y + 8.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		if is_instance_valid(star_lbl):
			star_lbl.add_theme_color_override("font_color", STAR_DIM_COL)
			star_lbl.position.y = base_y
			star_lbl.scale = Vector2.ONE
	)

func set_player_names(p1_name: String, p2_name: String) -> void:
	if p1_label: p1_label.text = p1_name
	if p2_label: p2_label.text = p2_name

func register_hit() -> void:
	combo_count += 1
	combo_timer = COMBO_WINDOW_SECONDS
	combo_label.visible = true
	combo_label.text = "%d HITS!" % combo_count
	combo_label.modulate = Color(0.2, 0.9, 1.0) if combo_count < 3 else Color(1.0, 0.8, 0.1)

var _banner_tween: Tween = null

func show_banner(title: String, subtitle: String = "") -> void:
	banner_label.text = title
	banner_label.visible = true
	if subtitle != "":
		sub_banner.text = subtitle
		sub_banner.visible = true
	else:
		sub_banner.visible = false

	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	banner_label.pivot_offset = banner_label.size * 0.5
	banner_label.scale = Vector2(1.15, 1.15)
	_banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hide_banner() -> void:
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_label.visible = false
	sub_banner.visible = false
