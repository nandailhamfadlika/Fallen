class_name GrandVelvetLoungeStage
extends "res://src/stages/BaseStage.gd"

## GrandVelvetLoungeStage - Home Stage Butler (Rooftop Sky-Bistro)
## Parallax 9-layer, kabut pirus bergerak, rintik hujan malam tipis, dan kilau lentera bar.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "grand_velvet_lounge"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_7_giant_full_moon") as Node2D, 0.08)
	var mist := get_node_or_null("ParallaxLayers/Layer_6_turquoise_mist_and_lower_chasm") as Node2D
	_fx.add_parallax_layer(mist, 0.14)
	_fx.add_drifting_layer(mist, Vector2(20.0, 4.0), 0.32, 0.0)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_5_distant_hazy_pagoda_skyline") as Node2D, 0.18)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_4_mid_background_pagoda_buildings") as Node2D, 0.28)

	# Warm lantern/neon glow on the rooftop lounge facade
	var facade := get_node_or_null("ParallaxLayers/Layer_3_rooftop_lounge_back_facade") as Node2D
	if facade:
		_fx.add_flicker_glow(facade, Vector2(-180.0, -50.0), 0.85, Color(1.0, 0.78, 0.35, 1.0), Color(1.0, 0.42, 0.1, 0.0), 0.48)
		_fx.add_flicker_glow(facade, Vector2(180.0, -50.0), 0.85, Color(1.0, 0.78, 0.35, 1.0), Color(1.0, 0.42, 0.1, 0.0), 0.48)

	# Light evening rain streaks falling diagonally across the city night
	_fx.create_particles(
		self, Vector2(640.0, -20.0), 55, 1.15, Vector3(720.0, 20.0, 1.0),
		Vector3(-0.18, 1.0, 0.0), 4.0, 520.0, 680.0, Vector3(0.0, 120.0, 0.0),
		0.6, 1.0, Color(0.78, 0.90, 1.0, 0.28), false, true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
