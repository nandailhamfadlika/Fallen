class_name MadLabStage
extends "res://src/stages/BaseStage.gd"

## MadLabStage - Laboratorium Bawah Tanah
## Parallax multi-layer, kabut toksik bergerak, gelembung asam hijau naik, dan percikan plasma lab.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "mad_lab"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	var mid := get_node_or_null("ParallaxLayers/Layer_6_mid_background_lab_cave") as Node2D
	var mist := get_node_or_null("ParallaxLayers/Layer_5_toxic_mist") as Node2D

	_fx.add_parallax_layer(mid, 0.20)
	_fx.add_parallax_layer(mist, 0.30)
	_fx.add_drifting_layer(mist, Vector2(22.0, 5.0), 0.45, 0.0)

	# Rising toxic green bubbles & spores across lower lab abyss
	_fx.create_particles(
		self, Vector2(640.0, 620.0), 32, 3.2, Vector3(480.0, 60.0, 1.0),
		Vector3(0.0, -1.0, 0.0), 22.0, 18.0, 42.0, Vector3(0.0, -10.0, 0.0),
		0.3, 0.85, Color(0.32, 0.95, 0.42, 0.55), true
	)
	# Lab plasma/electric cyan sparks near upper bridge & side coils
	_fx.create_particles(
		self, Vector2(640.0, 260.0), 18, 1.1, Vector3(240.0, 40.0, 1.0),
		Vector3(0.0, -1.0, 0.0), 180.0, 25.0, 65.0, Vector3(0.0, 20.0, 0.0),
		0.18, 0.4, Color(0.35, 0.92, 1.0, 0.85), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
