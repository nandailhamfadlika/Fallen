class_name WildWestStage
extends "res://src/stages/BaseStage.gd"

## WildWestStage - Pos Terluar Ngarai Barat
## Parallax ngarai & batu jam matahari, serta hembusan angin debu/pasir gurun.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "wild_west"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_6_distant_canyon_and_sand") as Node2D, 0.16)
	_fx.add_parallax_layer(get_node_or_null("ParallaxLayers/Layer_5_stone_sundial_clock") as Node2D, 0.30)

	# Sweeping desert sand & dust wind across the canyon
	_fx.create_particles(
		self, Vector2(640.0, 420.0), 38, 3.0, Vector3(620.0, 240.0, 1.0),
		Vector3(1.0, -0.08, 0.0), 12.0, 65.0, 125.0, Vector3(0.0, 4.0, 0.0),
		0.22, 0.55, Color(0.95, 0.78, 0.52, 0.38), false
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
