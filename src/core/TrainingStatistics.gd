extends Node

## One observer per ordered fighter pair. The hitbox emits the same CombatData
## after Hurtbox.take_hit returns, including hits which already caused a KO.
signal changed

var last_hit_damage := 0.0
var combo_damage := 0.0
var combo_hits := 0
var max_combo_hits := 0
var max_combo_damage := 0.0

var _attacker: FighterBase
var _target: FighterBase
var _pending: CombatData
var _hp_before := 0.0
var _remaining := 0.0
var _finished := false

func watch(attacker: FighterBase, target: FighterBase) -> void:
	set_process(false)
	_attacker = attacker
	_target = target
	target.hurtbox.hit_received.connect(_before_damage)
	attacker.attack_hitbox.hit_landed.connect(_after_damage)
	attacker.died.connect(_on_attacker_died)
	target.died.connect(_on_target_died)

func _before_damage(data: CombatData) -> void:
	if data.attacker != _attacker:
		return
	_pending = data
	_hp_before = _target.current_hp

func _after_damage(target: Node2D, data: CombatData) -> void:
	if target != _target or data != _pending:
		return
	_pending = null
	var loss := _hp_before - _target.current_hp
	if loss <= 0.0:
		return
	if _finished:
		_clear_combo()
	last_hit_damage = loss
	combo_damage += loss
	combo_hits += 1
	max_combo_hits = maxi(max_combo_hits, combo_hits)
	max_combo_damage = maxf(max_combo_damage, combo_damage)
	_remaining = HUD.COMBO_WINDOW_SECONDS
	_finished = _target.current_hp <= 0.0
	set_process(true)
	changed.emit()

func _on_attacker_died(_cause: String) -> void:
	_finished = true

func _on_target_died(cause: String) -> void:
	# A lethal hit is still being resolved. Count it before closing the chain.
	if cause != "KO" or _pending == null:
		_finished = true

func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		_clear_combo()
		set_process(false)
		changed.emit()

func reset_statistics() -> void:
	set_process(false)
	_pending = null
	_hp_before = 0.0
	_remaining = 0.0
	_clear_combo()
	max_combo_hits = 0
	max_combo_damage = 0.0
	changed.emit()

func _clear_combo() -> void:
	last_hit_damage = 0.0
	combo_damage = 0.0
	combo_hits = 0
	_finished = false
