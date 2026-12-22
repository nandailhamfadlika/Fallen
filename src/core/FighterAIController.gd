class_name FighterAIController
extends RefCounted

## Intelligent AI Bot Controller for Fallen
## Compatible with FighterBase input interface (move_axis, jump_just_pressed, attack_just_pressed, etc.)
## Features adaptive tracking, platform recovery, 3-hit combo execution, and difficulty profiles.

enum Difficulty { EASY, MEDIUM, HARD }

var difficulty: Difficulty = Difficulty.MEDIUM
var fighter: CharacterBody2D = null # FighterBase
var target: CharacterBody2D = null  # FighterBase

# Input states read by FighterBase
var move_axis: float = 0.0
var jump_just_pressed: bool = false
var attack_just_pressed: bool = false
var dodge_just_pressed: bool = false
var dodge_held: bool = false
var down_just_pressed: bool = false
var up_just_pressed: bool = false
var left_just_pressed: bool = false
var right_just_pressed: bool = false
var start_just_pressed: bool = false

# Internal decision timers
var decision_timer: float = 0.0
var decision_interval: float = 0.2
var attack_cooldown: float = 0.0
var jump_cooldown: float = 0.0
var idle_pause_timer: float = 0.0

var stage_center_x: float = 640.0
var stage_kill_depth: float = 650.0

# Enhanced combat state for Medium & Hard (Easy remains unchanged)
var _block_hold_timer: float = 0.0
var _guard_punish_pending: bool = false
var _dash_cooldown: float = 0.0
var _strafe_timer: float = 0.0
var _strafe_dir: float = 0.0
var _style_profile: Dictionary = {}

# Tutorial scripted mode controls
var tutorial_mode: bool = false
var tutorial_behavior: String = "idle" # "idle" or "scripted_attack"
var _tutorial_windup_timer: float = 0.0

func _init(p_fighter: CharacterBody2D = null, diff_str: String = "medium") -> void:
	fighter = p_fighter
	set_difficulty(diff_str)
	_style_profile = _resolve_style_profile()

func set_difficulty(diff_str: String) -> void:
	match diff_str.to_lower():
		"easy":
			difficulty = Difficulty.EASY
			decision_interval = 0.42
		"hard":
			difficulty = Difficulty.HARD
			decision_interval = 0.08
		_:
			difficulty = Difficulty.MEDIUM
			decision_interval = 0.17

func _resolve_style_profile() -> Dictionary:
	var f_name: String = ""
	if fighter and "fighter_name" in fighter:
		f_name = str(fighter.fighter_name).to_lower()
	# Zoner / Mid-Range
	if f_name in ["rin", "om hami", "muslan"]:
		return {
			"archetype": "zoner",
			"attack_range": 102.0,
			"block_bias": 1.25,
			"dash_bias": 0.75,
			"air_bias": 0.85,
			"backstep_bias": 1.45,
			"chain_bias": 1.0
		}
	# Rushdown / Aerial
	if f_name in ["kemet", "sunkibo", "butler"]:
		return {
			"archetype": "rushdown",
			"attack_range": 86.0,
			"block_bias": 0.90,
			"dash_bias": 1.35,
			"air_bias": 1.45,
			"backstep_bias": 0.90,
			"chain_bias": 1.08
		}
	# Close Brawler / Punisher (Aron, Mike, default)
	return {
		"archetype": "brawler",
		"attack_range": 82.0,
		"block_bias": 1.05,
		"dash_bias": 1.0,
		"air_bias": 1.0,
		"backstep_bias": 0.80,
		"chain_bias": 1.15
	}

func get_style_profile() -> Dictionary:
	if _style_profile.is_empty():
		_style_profile = _resolve_style_profile()
	return _style_profile

func update() -> void:
	# Reset single-frame action pulses
	jump_just_pressed = false
	attack_just_pressed = false
	dodge_just_pressed = false
	dodge_held = false
	down_just_pressed = false
	up_just_pressed = false
	left_just_pressed = false
	right_just_pressed = false
	
	if not fighter or not is_instance_valid(fighter):
		move_axis = 0.0
		return
	
	# If input disabled (match start freeze), dead, or celebrating victory, do nothing
	if "input_enabled" in fighter and not fighter.input_enabled:
		move_axis = 0.0
		return
	if "current_state" in fighter and (fighter.current_state == FighterBase.State.DEAD or fighter.current_state == FighterBase.State.VICTORY):
		move_axis = 0.0
		return
	
	# Cooldown updates (using standard frame delta ~1/60s)
	var dt = 0.0166
	decision_timer -= dt
	if attack_cooldown > 0.0:
		attack_cooldown -= dt
	if jump_cooldown > 0.0:
		jump_cooldown -= dt
	if _dash_cooldown > 0.0:
		_dash_cooldown -= dt
	if _strafe_timer > 0.0:
		_strafe_timer -= dt
	if idle_pause_timer > 0.0:
		idle_pause_timer -= dt
		move_axis = 0.0
		return

	# Acquire target if missing or dead
	if not target or not is_instance_valid(target) or ("current_state" in target and target.current_state == FighterBase.State.DEAD):
		_find_target()

	# 1. CRITICAL: Platform & Abyss Recovery
	if _handle_recovery():
		_block_hold_timer = 0.0
		_strafe_timer = 0.0
		return

	if tutorial_mode:
		_update_tutorial_behavior(dt)
		return

	# Continuous per-frame combat assists for Medium & Hard (Easy stays untouched)
	if difficulty != Difficulty.EASY:
		if _process_continuous_combat(dt):
			return

	# 2. Strategic Decision Tick
	if decision_timer <= 0.0:
		decision_timer = decision_interval + randf_range(-0.04, 0.04)
		_make_combat_decision()

func _process_continuous_combat(dt: float) -> bool:
	if not target or not is_instance_valid(target):
		return false

	var prof := get_style_profile()
	var atk_range: float = float(prof.get("attack_range", 86.0))
	var air_bias: float = float(prof.get("air_bias", 1.0))
	var chain_bias: float = float(prof.get("chain_bias", 1.0))

	var dx: float = target.global_position.x - fighter.global_position.x
	var dy: float = target.global_position.y - fighter.global_position.y
	var dist_x: float = absf(dx)
	var dist_y: float = absf(dy)
	var dir_to_target: float = signf(dx) if dist_x > 6.0 else 0.0
	var tgt_attacking: bool = "current_state" in target and target.current_state == FighterBase.State.ATTACK

	# 1. Multi-frame real block hold (fixes legacy 1-frame block release bug)
	if _block_hold_timer > 0.0:
		_block_hold_timer = maxf(0.0, _block_hold_timer - dt)
		move_axis = 0.0
		dodge_held = true
		if not tgt_attacking and _block_hold_timer < 0.16:
			_block_hold_timer = 0.0
			dodge_held = false
			_guard_punish_pending = true
			return false
		return true

	# 2. Immediate guard-punish counter right after successfully holding block
	if _guard_punish_pending:
		if dist_x <= atk_range + 18.0 and dist_y <= 58.0 and attack_cooldown <= 0.0:
			move_axis = dir_to_target * 0.25
			attack_just_pressed = true
			attack_cooldown = 0.10 if difficulty == Difficulty.HARD else 0.16
			_guard_punish_pending = false
			return true
		elif dist_x > atk_range + 65.0:
			_guard_punish_pending = false

	# 3. Frame-responsive 3-hit combo chaining (ground & air)
	if "current_state" in fighter and fighter.current_state == FighterBase.State.ATTACK:
		if "can_chain_combo" in fighter and fighter.can_chain_combo and attack_cooldown <= 0.0:
			if dist_x <= atk_range + 48.0 and dist_y <= 78.0:
				var chain_chance: float = (0.55 if difficulty == Difficulty.MEDIUM else 0.84) * chain_bias
				if randf() < minf(0.97, chain_chance):
					attack_just_pressed = true
					attack_cooldown = 0.09 if difficulty == Difficulty.HARD else 0.14
					return true
		return false

	# 4. Mid-air combo starter when close to target in the air
	if not fighter.is_on_floor() and "current_state" in fighter and fighter.current_state in [FighterBase.State.JUMP, FighterBase.State.FALL]:
		if dist_x <= atk_range + 20.0 and dist_y <= 68.0 and attack_cooldown <= 0.0:
			var air_atk_chance: float = (0.42 if difficulty == Difficulty.MEDIUM else 0.78) * air_bias
			if randf() < minf(0.96, air_atk_chance):
				move_axis = dir_to_target * 0.6
				attack_just_pressed = true
				attack_cooldown = 0.12 if difficulty == Difficulty.HARD else 0.18
				return true

	# 5. Active footsies / micro-backstep weave
	if _strafe_timer > 0.0:
		if tgt_attacking and dist_x <= atk_range + 24.0:
			_strafe_timer = 0.0
		else:
			move_axis = _strafe_dir
			return true

	return false

func _find_target() -> void:
	target = null
	var tree = fighter.get_tree()
	if not tree:
		return
	
	var fighters = tree.get_nodes_in_group("fighters")
	var best_dist = 999999.0
	for f in fighters:
		if f != fighter and is_instance_valid(f):
			if "current_state" in f and f.current_state != FighterBase.State.DEAD:
				var d = fighter.global_position.distance_to(f.global_position)
				if d < best_dist:
					best_dist = d
					target = f

func _handle_recovery() -> bool:
	var f_pos = fighter.global_position
	var is_off_stage_horizontal = (f_pos.x < 240.0 or f_pos.x > 1040.0)
	var is_falling_deep = (f_pos.y > 480.0 and not fighter.is_on_floor())
	
	if is_off_stage_horizontal or is_falling_deep:
		# Direction towards center of the stage
		var dir_to_center = 1.0 if f_pos.x < stage_center_x else -1.0
		move_axis = dir_to_center
		
		# Wall slide recovery (Wall Jump towards center)
		if fighter.is_on_wall():
			if jump_cooldown <= 0.0:
				jump_just_pressed = true
				jump_cooldown = 0.25
				return true
		
		# Air Jump recovery if falling
		if not fighter.is_on_floor() and fighter.velocity.y > 20.0:
			var jumps_left = fighter.get("air_jumps_left") if "air_jumps_left" in fighter else 0
			if jumps_left > 0 and jump_cooldown <= 0.0:
				jump_just_pressed = true
				jump_cooldown = 0.35
				return true
		return true
	
	return false

func _make_combat_decision() -> void:
	if not target or not is_instance_valid(target):
		move_axis = 0.0
		return
	
	var my_pos = fighter.global_position
	var tgt_pos = target.global_position
	var dx = tgt_pos.x - my_pos.x
	var dy = tgt_pos.y - my_pos.y
	var dist_x = abs(dx)
	var dist_y = abs(dy)
	var dir_to_target = sign(dx) if dist_x > 8.0 else 0.0
	
	# Easy mode keeps the original relaxed behavior unchanged
	if difficulty == Difficulty.EASY:
		if randf() < 0.22:
			idle_pause_timer = randf_range(0.3, 0.5)
			move_axis = 0.0
			return
		var easy_attack_range = 80.0
		if dist_x <= easy_attack_range and dist_y <= 50.0:
			move_axis = dir_to_target * 0.15
			if randf() < 0.45 and attack_cooldown <= 0.0:
				attack_just_pressed = true
				attack_cooldown = randf_range(0.18, 0.30)
			return
		move_axis = dir_to_target
		if dy < -65.0:
			if fighter.is_on_floor() and jump_cooldown <= 0.0 and dist_x < 200.0:
				jump_just_pressed = true
				jump_cooldown = 0.45
		elif dy > 75.0 and dist_x < 120.0 and fighter.is_on_floor():
			down_just_pressed = true
			jump_just_pressed = true
			jump_cooldown = 0.35
		return

	# Enhanced Medium & Hard strategic decision making with character style profiles
	var prof := get_style_profile()
	var atk_range: float = float(prof.get("attack_range", 86.0))
	var block_bias: float = float(prof.get("block_bias", 1.0))
	var dash_bias: float = float(prof.get("dash_bias", 1.0))
	var air_bias: float = float(prof.get("air_bias", 1.0))
	var backstep_bias: float = float(prof.get("backstep_bias", 1.0))
	var tgt_attacking: bool = "current_state" in target and target.current_state == FighterBase.State.ATTACK

	# Medium occasional brief hesitation so it stays fair below Hard
	if difficulty == Difficulty.MEDIUM and not tgt_attacking and randf() < 0.04:
		idle_pause_timer = randf_range(0.12, 0.22)
		move_axis = 0.0
		return

	# Defensive reaction: real multi-frame block hold or evasive back-dash
	if tgt_attacking and dist_x <= atk_range + 36.0 and dist_y <= 62.0:
		var block_chance: float = (0.26 if difficulty == Difficulty.MEDIUM else 0.52) * block_bias
		if randf() < minf(0.85, block_chance):
			_block_hold_timer = randf_range(0.22, 0.36) if difficulty == Difficulty.MEDIUM else randf_range(0.26, 0.42)
			dodge_held = true
			move_axis = 0.0
			_guard_punish_pending = true
			return
		var evade_chance: float = (0.0 if difficulty == Difficulty.MEDIUM else 0.22) * dash_bias
		if _dash_cooldown <= 0.0 and randf() < evade_chance:
			move_axis = -dir_to_target
			dodge_just_pressed = true
			_dash_cooldown = 2.1
			return

	# Close-range offense & footsies backstep bait
	if dist_x <= atk_range and dist_y <= 55.0:
		var backstep_chance: float = (0.10 if difficulty == Difficulty.MEDIUM else 0.15) * backstep_bias
		if not tgt_attacking and fighter.is_on_floor() and randf() < backstep_chance:
			_strafe_timer = randf_range(0.14, 0.24)
			_strafe_dir = -dir_to_target
			move_axis = _strafe_dir
			return

		move_axis = dir_to_target * 0.20
		var attack_chance: float = 0.84 if difficulty == Difficulty.MEDIUM else 0.95
		if randf() < attack_chance and attack_cooldown <= 0.0:
			attack_just_pressed = true
			attack_cooldown = randf_range(0.08, 0.14) if difficulty == Difficulty.HARD else randf_range(0.14, 0.22)
		return

	# Mid-range mixups: Tactical Gap-Close Dash & Jump-In Aerial Pressure
	if dist_x > atk_range and dist_x <= 300.0:
		if _dash_cooldown <= 0.0 and dist_x >= 145.0 and dist_y <= 55.0:
			var dash_chance: float = (0.22 if difficulty == Difficulty.MEDIUM else 0.45) * dash_bias
			if randf() < minf(0.75, dash_chance):
				move_axis = dir_to_target
				dodge_just_pressed = true
				_dash_cooldown = 2.2
				return

		if fighter.is_on_floor() and jump_cooldown <= 0.0 and dist_x >= 95.0 and dist_x <= 220.0:
			var jump_in_chance: float = (0.16 if difficulty == Difficulty.MEDIUM else 0.32) * air_bias
			if dy < -40.0 or randf() < minf(0.55, jump_in_chance):
				move_axis = dir_to_target
				jump_just_pressed = true
				jump_cooldown = 0.45
				return

	# Approaching target
	move_axis = dir_to_target

	# Target is on higher platform
	if dy < -65.0:
		if fighter.is_on_floor() and jump_cooldown <= 0.0:
			if dist_x < 220.0:
				jump_just_pressed = true
				jump_cooldown = 0.42
	
	# Target is on lower platform
	elif dy > 75.0 and dist_x < 120.0 and fighter.is_on_floor():
		# Try drop-through platform
		down_just_pressed = true
		jump_just_pressed = true
		jump_cooldown = 0.35

func _update_tutorial_behavior(dt: float) -> void:
	if tutorial_behavior == "idle":
		move_axis = 0.0
		if target and is_instance_valid(target) and fighter.has_method("set_facing"):
			if "current_state" in fighter and fighter.current_state == FighterBase.State.IDLE:
				var dx_idle: float = target.global_position.x - fighter.global_position.x
				if absf(dx_idle) > 12.0:
					fighter.set_facing(1 if dx_idle > 0.0 else -1)
		return

	if tutorial_behavior == "scripted_attack":
		if not target or not is_instance_valid(target):
			move_axis = 0.0
			return

		var my_pos: Vector2 = fighter.global_position
		var tgt_pos: Vector2 = target.global_position
		var dx: float = tgt_pos.x - my_pos.x
		var dy: float = tgt_pos.y - my_pos.y
		var dist_x: float = absf(dx)
		var dist_y: float = absf(dy)

		# Follow vertically if player climbed or dropped to another platform
		if dy < -65.0 and dist_x < 220.0 and fighter.is_on_floor() and jump_cooldown <= 0.0:
			jump_just_pressed = true
			jump_cooldown = 0.5
		elif dy > 75.0 and dist_x < 140.0 and fighter.is_on_floor() and jump_cooldown <= 0.0:
			down_just_pressed = true
			jump_cooldown = 0.4

		if dist_x > 82.0:
			move_axis = signf(dx)
			_tutorial_windup_timer = 0.35
		elif dist_y <= 58.0:
			move_axis = 0.0
			if absf(dx) > 4.0 and fighter.has_method("set_facing"):
				fighter.set_facing(1 if dx > 0.0 else -1)
			if attack_cooldown <= 0.0:
				if _tutorial_windup_timer > 0.0:
					_tutorial_windup_timer -= dt
				else:
					attack_just_pressed = true
					attack_cooldown = 1.65
					_tutorial_windup_timer = 0.35
		else:
			move_axis = signf(dx) * 0.5
		return
