extends CanvasLayer
## World-space, one-shot visuals. Only gameplay signals can start an effect.
const ROOT := "res://assets/vfx/aron/"
const EMITTER := &"EffekseerEmitter2D"

var _effects: Dictionary = {}
var _anchors: Dictionary = {}

func _ready() -> void:
	# Effekseer 2D needs an unscaled canvas. Project world points below the HUD.
	process_priority = 100
	if not ClassDB.can_instantiate(EMITTER):
		return
	for key in [&"Impact", &"Dash", &"Lift"]:
		var path := ROOT + "VFX_Aron%s.efkefc" % key
		if ResourceLoader.exists(path):
			_effects[key] = load(path)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_canvas_transform()
	for emitter: Node2D in _anchors:
		emitter.transform = camera * _anchors[emitter]

func track(aron: Aron) -> void:
	aron.state_changed.connect(_on_state.bind(aron))
	aron.jumped.connect(_on_jump.bind(aron))

func _on_state(previous: int, current: int, aron: Aron) -> void:
	if current == FighterBase.State.DASH and previous != current:
		var center := aron.global_position + Vector2(aron.facing_direction * 22, -40)
		_emit(&"Dash", center, 57.0, aron.facing_direction < 0)

func _on_jump(second: bool, aron: Aron) -> void:
	if second:
		_emit(&"Lift", aron.global_position + Vector2.DOWN * 3, 51.0)

func impact(point: Vector2, step: int, direction: Vector2) -> bool:
	var size := 54.0 if step == 3 else (39.0 if step == 2 else 32.0)
	return _emit(&"Impact", point, size, false, direction.angle())

func _emit(key: StringName, point: Vector2, size: float, mirror := false, angle := 0.0) -> bool:
	if not _effects.get(key):
		return false
	var emitter := ClassDB.instantiate(EMITTER) as Node2D
	emitter.set("autoplay", false)
	emitter.set("autofree", true)
	emitter.set("effect", _effects[key])
	emitter.set("flip_h", mirror)
	var anchor := Transform2D(angle, Vector2.ONE * size, 0.0, point)
	_anchors[emitter] = anchor
	emitter.transform = get_viewport().get_canvas_transform() * anchor
	emitter.tree_exiting.connect(func(): _anchors.erase(emitter))
	emitter.name = "Aron" + String(key)
	add_child(emitter)
	if key == &"Impact":
		emitter.add_to_group("hit_impact_effect")
	emitter.call("play")
	# A headless viewport has no render callback to finish the native effect.
	get_tree().create_timer(0.65, false).timeout.connect(emitter.queue_free)
	return true
