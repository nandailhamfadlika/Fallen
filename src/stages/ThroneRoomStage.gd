class_name ThroneRoomStage
extends "res://src/stages/BaseStage.gd"

## ThroneRoomStage - Singgasana The First Fallen (Final Boss & VS Mode)
## Parallax 12-layer, kabut rendah bergerak, partikel debu di berkas cahaya tahta, dan bara void.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "throne_room"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_10_central_light_beam") as Node2D, 0.12)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_9_distant_broken_pillars_and_rocky_outcrop") as Node2D, 0.16)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_8_gothic_arches_pillars_and_banners") as Node2D, 0.24)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_7_flying_ravens") as Node2D, 0.30)
	# Layer_6_central_throne_and_staircase stays locked (1.0x) to MainArena so there is never a gap
	var fog := get_node_or_null("ParallaxLayers/Layer_2_low_fog_and_mist") as Node2D
	_fx.add_parallax_layer(fog, 0.55)
	_fx.add_drifting_layer(fog, Vector2(24.0, 4.0), 0.35, 0.0)

	# Cold dust motes drifting inside the vertical throne light shaft
	_fx.create_particles(
		self, Vector2(640.0, 260.0), 34, 4.5, Vector3(130.0, 240.0, 1.0),
		Vector3(0.0, 1.0, 0.0), 25.0, 6.0, 16.0, Vector3(0.0, 2.0, 0.0),
		0.18, 0.45, Color(0.72, 0.88, 1.0, 0.52), true
	)
	# Subtle void embers rising near the throne stairs
	_fx.create_particles(
		self, Vector2(640.0, 450.0), 20, 3.0, Vector3(220.0, 30.0, 1.0),
		Vector3(0.0, -1.0, 0.0), 30.0, 12.0, 28.0, Vector3(0.0, -6.0, 0.0),
		0.2, 0.45, Color(0.55, 0.78, 1.0, 0.45), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
