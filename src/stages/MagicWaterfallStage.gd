class_name MagicWaterfallStage
extends "res://src/stages/BaseStage.gd"

## MagicWaterfallStage - Air Terjun Mistis
## Parallax 12-layer, semburan kabut air terjun, dan kunang-kunang emas-hijau melayang.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "magic_waterfall"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_9_waterfall_and_river") as Node2D, 0.25)
	var ribbons := get_node_or_null("ParallaxLayers/Layer_3_floating_ribbons_and_fireflies") as Node2D
	_fx.add_parallax_layer(ribbons, 0.45)
	_fx.add_drifting_layer(ribbons, Vector2(8.0, 10.0), 0.7, 0.4)

	# Waterfall mist spray rising at the river basin
	_fx.create_particles(
		self, Vector2(410.0, 540.0), 34, 2.4, Vector3(130.0, 45.0, 1.0),
		Vector3(0.0, -1.0, 0.0), 55.0, 20.0, 48.0, Vector3(0.0, -6.0, 0.0),
		0.7, 1.8, Color(0.75, 0.92, 1.0, 0.35), false
	)
	# Floating golden-green fireflies across the stage
	_fx.create_particles(
		self, Vector2(640.0, 340.0), 28, 3.8, Vector3(540.0, 220.0, 1.0),
		Vector3(0.2, -1.0, 0.0), 180.0, 8.0, 22.0, Vector3(0.0, -3.0, 0.0),
		0.22, 0.48, Color(0.82, 1.0, 0.48, 0.85), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
