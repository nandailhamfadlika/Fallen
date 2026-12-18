class_name RooftopStage
extends "res://src/stages/BaseStage.gd"

## RooftopStage - Atap Kota Metropolitan
## Parallax kota bertingkat, samsak bergoyang halus, dan partikel debu kota malam.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "rooftop"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_4_distant_city_skyline") as Node2D, 0.14)
	var bag := get_node_or_null("ParallaxLayers/Layer_1_hanging_red_punching_bag") as Node2D
	_fx.add_sway_layer(bag, 1.4, 1.6, 0.0)

	# Drifting warm city night dust & wind motes
	_fx.create_particles(
		self, Vector2(640.0, 320.0), 30, 4.2, Vector3(600.0, 260.0, 1.0),
		Vector3(1.0, 0.12, 0.0), 18.0, 24.0, 52.0, Vector3(0.0, 0.0, 0.0),
		0.18, 0.42, Color(1.0, 0.86, 0.65, 0.42), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
