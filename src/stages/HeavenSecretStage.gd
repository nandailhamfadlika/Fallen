class_name HeavenSecretStage
extends "res://src/stages/BaseStage.gd"

## HeavenSecretStage - Alam Rahasia Kahyangan
## Parallax 12-layer dengan 4 awan emas bergerak independen, lentera/tongkat bercahaya, dan kilau surgawi.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "heaven_secret"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_10_distant_temples") as Node2D, 0.14)

	# 4 independent drifting golden clouds
	var c1 := get_node_or_null("ParallaxLayers/Layer_6_small_golden_cloud_upper_left") as Node2D
	var c2 := get_node_or_null("ParallaxLayers/Layer_7_small_golden_cloud_middle_right") as Node2D
	var c3 := get_node_or_null("ParallaxLayers/Layer_8_small_golden_cloud_left_middle") as Node2D
	var c4 := get_node_or_null("ParallaxLayers/Layer_9_small_golden_cloud_lower_right") as Node2D
	_fx.add_parallax_layer(c1, 0.24)
	_fx.add_parallax_layer(c2, 0.28)
	_fx.add_parallax_layer(c3, 0.32)
	_fx.add_parallax_layer(c4, 0.26)
	_fx.add_drifting_layer(c1, Vector2(26.0, 5.0), 0.38, 0.0)
	_fx.add_drifting_layer(c2, Vector2(-24.0, 6.0), 0.32, 1.5)
	_fx.add_drifting_layer(c3, Vector2(20.0, 4.0), 0.42, 3.1)
	_fx.add_drifting_layer(c4, Vector2(-28.0, 5.0), 0.35, 4.7)

	# Lantern & sacred golden sparkles
	var lanterns := get_node_or_null("ParallaxLayers/Layer_2_lanterns") as Node2D
	if lanterns:
		_fx.add_flicker_glow(lanterns, Vector2(-120.0, -40.0), 0.9, Color(1.0, 0.88, 0.45, 1.0), Color(1.0, 0.55, 0.15, 0.0), 0.5)
		_fx.add_flicker_glow(lanterns, Vector2(180.0, -20.0), 0.9, Color(1.0, 0.88, 0.45, 1.0), Color(1.0, 0.55, 0.15, 0.0), 0.5)

	_fx.create_particles(
		self, Vector2(640.0, 340.0), 34, 3.8, Vector3(560.0, 240.0, 1.0),
		Vector3(0.15, -1.0, 0.0), 45.0, 10.0, 26.0, Vector3(0.0, -5.0, 0.0),
		0.22, 0.55, Color(1.0, 0.92, 0.55, 0.78), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
