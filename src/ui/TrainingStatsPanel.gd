extends Control

const Stats = preload("res://src/core/TrainingStatistics.gd")
const FONT = preload("res://assets/fonts/MetalMania-Regular.ttf")
const GOLD := Color("ffdb83")
const CYAN := Color("61e5ff")
const IVORY := Color("f6eee1")

var _stats: Stats

func bind(stats: Stats) -> void:
	_stats = stats
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(40, 111)
	size = Vector2(218, 159)
	stats.changed.connect(queue_redraw)
	LocalizationManager.locale_changed.connect(_on_locale_changed)
	queue_redraw()

func _on_locale_changed(_locale: String) -> void:
	queue_redraw()

func _draw() -> void:
	var id := LocalizationManager.get_locale() == "id"
	draw_colored_polygon(PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y - 12),
		Vector2(size.x - 12, size.y), Vector2(0, size.y)
	]), Color("0b0914db"))
	draw_rect(Rect2(0, 0, 3, 87), CYAN)
	draw_rect(Rect2(0, 91, 3, 68), GOLD)
	draw_line(Vector2(13, 89), Vector2(size.x - 13, 89), Color("ad895b99"))
	_row(25, "HIT KOMBO" if id else "COMBO HITS", str(_stats.combo_hits), CYAN, 21)
	_row(53, "HIT TERAKHIR" if id else "LAST DAMAGE", _damage(_stats.last_hit_damage), IVORY)
	_row(78, "DAMAGE KOMBO" if id else "COMBO DAMAGE", _damage(_stats.combo_damage), IVORY)
	_row(116, "REKOR HIT" if id else "BEST HITS", str(_stats.max_combo_hits), GOLD)
	_row(142, "REKOR DAMAGE" if id else "BEST DAMAGE", _damage(_stats.max_combo_damage), GOLD)

func _damage(value: float) -> String:
	return String.num(value, 3)

func _row(y: float, title: String, value: String, color: Color, font_size: int = 17) -> void:
	draw_string(FONT, Vector2(14, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	draw_string(FONT, Vector2(14, y), value, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 28, font_size + 1, color)
