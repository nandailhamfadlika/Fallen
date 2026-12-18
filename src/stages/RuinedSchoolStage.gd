class_name RuinedSchoolStage
extends "res://src/stages/BaseStage.gd"

## RuinedSchoolStage - Reruntuhan Sekolah (Campaign & VS)
## Parallax 11-layer, asap membumbung bergerak, partikel vortex di dasar jurang, dan abu melayang.

var _fx: ParallaxStageHelper

func _get_stage_id() -> String:
	return "ruined_school"

func _ready() -> void:
	super._ready()
	var cam := get_node_or_null("Camera2D") as Camera2D
	_fx = ParallaxStageHelper.new(cam)

	var smoke := get_node_or_null("ParallaxLayers/Layer_9_rising_smoke_plumes") as Node2D
	_fx.add_drifting_layer(smoke, Vector2(6.0, 3.0), 0.35, 0.2)

	# Swirling purple-crimson vortex embers rising from the abyss pit
	_fx.create_particles(
		self, Vector2(640.0, 660.0), 30, 2.8, Vector3(320.0, 35.0, 1.0),
		Vector3(0.0, -1.0, 0.0), 35.0, 22.0, 48.0, Vector3(0.0, -12.0, 0.0),
		0.25, 0.65, Color(0.78, 0.35, 0.95, 0.65), true
	)
	# Floating ash & sunset dust across the schoolyard
	_fx.create_particles(
		self, Vector2(640.0, 340.0), 26, 4.5, Vector3(580.0, 240.0, 1.0),
		Vector3(0.6, -0.3, 0.0), 35.0, 14.0, 30.0, Vector3(0.0, -4.0, 0.0),
		0.18, 0.40, Color(1.0, 0.72, 0.55, 0.45), true
	)

func _process(delta: float) -> void:
	super._process(delta)
	if _fx:
		_fx.update(delta)
