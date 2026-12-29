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
	var sm: Node = get_node_or_null("/root/SaveManager")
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
			var seen_universal: bool = sm != null and sm.has_method("is_cutscene_seen") and bool(sm.call("is_cutscene_seen", current_character, "universal_prologue"))
			if seen_universal:
				if am:
					am.stop_bgm(0.5)
				vn_player.play_character_prologue(current_character, func():
					_on_all_prologues_completed()
				)
			else:
				if am:
					am.play_bgm("story_prologue", 0.8)
				vn_player.play_universal_prologue(func():
					_on_universal_prologue_done()
				)

func _on_universal_prologue_done() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("mark_cutscene_seen"):
		sm.call("mark_cutscene_seen", current_character, "universal_prologue")

	# Stop universal prologue BGM before character-specific prologue begins
	var am := get_node_or_null("/root/AudioManager")
	if am:
		am.stop_bgm(0.6)

	# Phase 2: Play Character-Specific Prologue
	vn_player.play_character_prologue(current_character, func():
		_on_all_prologues_completed()
	)

func _on_all_prologues_completed() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("mark_cutscene_seen"):
		sm.call("mark_cutscene_seen", current_character, "prologue")

	var gm = get_node_or_null("/root/GameManager")
	if gm:
		if "campaign_cutscene_replay_only" in gm and bool(gm.campaign_cutscene_replay_only):
			gm.campaign_cutscene_replay_only = false
			gm.go_to_campaign_level_select(current_character)
		elif gm.has_method("launch_campaign_round_battle"):
			gm.launch_campaign_round_battle(current_character, 1)
		else:
			gm.launch_match()

func _on_facing_the_fallen_done() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm and sm.has_method("mark_cutscene_seen"):
		sm.call("mark_cutscene_seen", current_character, "preboss")

	var gm = get_node_or_null("/root/GameManager")
	if gm:
		if "campaign_cutscene_replay_only" in gm and bool(gm.campaign_cutscene_replay_only):
			gm.campaign_cutscene_replay_only = false
			gm.go_to_campaign_level_select(current_character)
		elif gm.has_method("launch_campaign_round_battle"):
			gm.launch_campaign_round_battle(current_character, 8)
		else:
			gm.start_campaign_stage(8)

func _on_epilogue_done() -> void:
	# Safeguard completion tracking (idempotent) then show Ending Credits -> Congrats Panel
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm:
		if sm.has_method("mark_cutscene_seen"):
			sm.call("mark_cutscene_seen", current_character, "epilogue")
		if sm.has_method("mark_hero_completed"):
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
		gm.campaign_cutscene_replay_only = false
		gm.campaign_story_mode = "prologue"
		if gm.has_method("go_to_campaign_level_select"):
			gm.go_to_campaign_level_select(current_character)
		else:
			gm.go_to_main_menu()
