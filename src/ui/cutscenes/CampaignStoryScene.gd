class_name CampaignStoryScene
extends Control

## CampaignStoryScene - Orchestrates the Story Mode Narrative Flow
## Handles:
## 1. Prologue: Universal Prologue (11 slides) -> Character Prologue -> Campaign Stage 1
## 2. Facing The Fallen: Pre-Boss Intro Cutscene -> Final Boss Stage 6
## 3. Epilogue: Character Epilogue after defeating The First Fallen -> Ending Credits -> Congrats -> Main Menu

const CampaignEndingOverlayScript = preload("res://src/ui/cutscenes/CampaignEndingOverlay.gd")

@onready var vn_player: VisualNovelPlayer = $VisualNovelPlayer

var current_character: String = "aron"
var story_mode: String = "prologue"
var _ending_overlay: CampaignEndingOverlay = null

func _ready() -> void:
	var gm = get_node_or_null("/root/GameManager")
	if gm:
		current_character = gm.p1_character
		if "campaign_story_mode" in gm and not gm.campaign_story_mode.is_empty():
			story_mode = gm.campaign_story_mode
	if current_character.is_empty():
		current_character = "aron"
		
	vn_player.auto_start = false

	var am := get_node_or_null("/root/AudioManager")
	match story_mode:
		"facing_the_fallen":
			if am:
				am.stop_bgm(0.5)
			vn_player.play_facing_the_fallen_intro(current_character, func():
				_on_facing_the_fallen_done()
			)
		"epilogue":
			if am:
				am.stop_bgm(0.5)
			vn_player.play_character_epilogue(current_character, func():
				_on_epilogue_done()
			)
		_: # "prologue"
			if am:
				am.play_bgm("story_prologue", 0.8)
			vn_player.play_universal_prologue(func():
				_on_universal_prologue_done()
			)

func _on_universal_prologue_done() -> void:
	# Stop universal prologue BGM before character-specific prologue begins
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.stop_bgm(0.6)

	# Phase 2: Play Character-Specific Prologue
	vn_player.play_character_prologue(current_character, func():
		_on_all_prologues_completed()
	)

func _on_all_prologues_completed() -> void:
	# Proceeds to Stage 1 of the Campaign Mode
	var gm = get_node_or_null("/root/GameManager")
	if gm:
		if gm.has_method("start_campaign_stage_1"):
			gm.start_campaign_stage_1()
		else:
			gm.launch_match()

func _on_facing_the_fallen_done() -> void:
	# Proceeds to Final Boss Stage 6
	var gm = get_node_or_null("/root/GameManager")
	if gm:
		gm.start_campaign_stage(6)

func _on_epilogue_done() -> void:
	# Safeguard completion tracking (idempotent) then show Ending Credits -> Congrats Panel
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("mark_hero_completed"):
		sm.call("mark_hero_completed", current_character)

	if vn_player:
		vn_player.visible = false
		vn_player.set_process(false)
		vn_player.set_process_input(false)

	var gm: Node = get_node_or_null("/root/GameManager")
	var diff: String = "medium"
	if gm and "campaign_difficulty" in gm:
		diff = str(gm.campaign_difficulty)

	if not _ending_overlay:
		_ending_overlay = CampaignEndingOverlayScript.new()
		_ending_overlay.name = "CampaignEndingOverlay"
		add_child(_ending_overlay)
		_ending_overlay.return_to_menu_requested.connect(_return_to_main_menu)
	_ending_overlay.start_ending(current_character, diff)


func _return_to_main_menu() -> void:
	var gm: Node = get_node_or_null("/root/GameManager")
	if gm:
		gm.game_mode = "pvp"
		gm.campaign_story_mode = "prologue"
		gm.go_to_main_menu()
