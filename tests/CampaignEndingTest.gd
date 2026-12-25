extends Node
## Headless verification for SaveManager completion tracking, custom ending BGM,
## Ending Credits (Noxvera Studio), and Story Mode Congrats Panel (ID + EN).

var failed: bool = false
var _had_backup: bool = false
var _backup_bytes: PackedByteArray = PackedByteArray()
var _original_locale: String = "en"
var _menu_returned: bool = false


func _ready() -> void:
	_original_locale = LocalizationManager.get_locale()
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		var f: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.READ)
		if f:
			_backup_bytes = f.get_buffer(f.get_length())
			f.close()
			_had_backup = true

	await _test_save_manager_completion()
	await _test_ending_bgm()
	await _test_story_ending_flow()
	_restore_backup()

	AudioManager.stop_all_audio(true)
	await _ticks(2)
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	print("CAMPAIGN ENDING TEST ", "FAIL" if failed else "OK")
	get_tree().quit(1 if failed else 0)


func _reset_save_for_test() -> void:
	SaveManager._cached_save_data = {
		"version": SaveManager.SAVE_VERSION,
		"has_active_run": false,
		"completed_heroes": []
	}
	SaveManager._is_loaded = true
	if FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(SaveManager.SAVE_PATH)


func _test_save_manager_completion() -> void:
	_reset_save_for_test()
	_check("save clean count=0", SaveManager.get_completed_count() == 0)
	_check("save mark aron", SaveManager.mark_hero_completed("aron"))
	_check("save aron completed", SaveManager.is_hero_completed("aron") and SaveManager.get_completed_count() == 1)

	# Duplicate mark should keep count at 1
	SaveManager.mark_hero_completed("ARON")
	_check("save dedup count=1", SaveManager.get_completed_count() == 1)

	# Invalid hero ignored
	_check("save ignores invalid hero", not SaveManager.mark_hero_completed("dummy"))

	# Clearing active run preserves completed_heroes
	SaveManager.clear_campaign_save()
	_check("save clear keeps no active run", not SaveManager.has_active_campaign())
	_check("save clear preserves completed=1", SaveManager.get_completed_count() == 1)

	# Starting a new campaign run preserves completed_heroes
	SaveManager.save_campaign_progress("rin", "hard", 1, ["mike"], ["temple_ruin"])
	_check("save new run preserves completed=1", SaveManager.get_completed_count() == 1)

	# Reload from disk preserves completed_heroes
	SaveManager._is_loaded = false
	SaveManager.load_campaign_data()
	_check("save reload from disk completed=1", SaveManager.get_completed_count() == 1 and SaveManager.is_hero_completed("aron"))
	await _ticks(1)


func _test_ending_bgm() -> void:
	_check("audio BGM_PATHS has story_ending", AudioManager.BGM_PATHS.has("story_ending"))
	var path: String = str(AudioManager.BGM_PATHS.get("story_ending", ""))
	_check("audio story_ending exists", ResourceLoader.exists(path))
	var res: Resource = load(path)
	_check("audio story_ending is AudioStream", res is AudioStream)
	await _ticks(1)


func _test_story_ending_flow() -> void:
	_reset_save_for_test()
	SaveManager.mark_hero_completed("aron")
	LocalizationManager.set_locale("id", false)

	GameManager.p1_character = "aron"
	GameManager.campaign_story_mode = "epilogue"
	GameManager.campaign_difficulty = "hard"

	var story_scene: CampaignStoryScene = preload("res://src/ui/cutscenes/CampaignStoryScene.tscn").instantiate() as CampaignStoryScene
	add_child(story_scene)
	await _ticks(2)

	story_scene._on_epilogue_done()
	await _ticks(2)

	var overlay: CampaignEndingOverlay = story_scene._ending_overlay
	_check("ending overlay spawned", overlay != null)
	if not overlay:
		story_scene.queue_free()
		return

	_check("ending starts in CREDITS", overlay.get_phase() == CampaignEndingOverlay.Phase.CREDITS)
	_check("ending bgm active", AudioManager.get_current_bgm_key() == "story_ending")

	overlay.skip_to_congrats()
	await _ticks(2)
	_check("ending transitioned to CONGRATS", overlay.get_phase() == CampaignEndingOverlay.Phase.CONGRATS)

	var dump_id: String = overlay.get_congrats_text_dump()
	_check("congrats ID has ARON", dump_id.contains("ARON"))
	_check("congrats ID has NOXVERA STUDIO", dump_id.contains("NOXVERA STUDIO"))
	_check("congrats ID has 1 / 8", dump_id.contains("1 / 8"))
	_check("congrats ID mentions 7", dump_id.contains("7"))

	LocalizationManager.set_locale("en", false)
	await _ticks(1)
	var dump_en: String = overlay.get_congrats_text_dump()
	_check("congrats EN has ARON", dump_en.contains("ARON"))
	_check("congrats EN has NOXVERA STUDIO", dump_en.contains("NOXVERA STUDIO"))
	_check("congrats EN has 1 / 8", dump_en.contains("1 / 8"))
	_check("congrats EN mentions 7", dump_en.contains("7"))

	# Mark all 8 playable heroes completed
	for hero_id: String in SaveManager.PLAYABLE_HERO_IDS:
		SaveManager.mark_hero_completed(hero_id)
	overlay.refresh_congrats_preview()
	await _ticks(1)
	var dump_all_en: String = overlay.get_congrats_text_dump()
	_check("congrats EN 8/8 special text", dump_all_en.contains("8 / 8") and dump_all_en.contains("EVERY FALLEN DESTINY"))

	LocalizationManager.set_locale("id", false)
	await _ticks(1)
	var dump_all_id: String = overlay.get_congrats_text_dump()
	_check("congrats ID 8/8 special text", dump_all_id.contains("8 / 8") and dump_all_id.contains("SELURUH TAKDIR FALLEN"))

	# Verify return signal fires after cooldown
	_menu_returned = false
	overlay.return_to_menu_requested.disconnect(story_scene._return_to_main_menu)
	overlay.return_to_menu_requested.connect(_on_test_return_requested)
	for i: int in 45:
		await _ticks(1)
	overlay.get_menu_button().pressed.emit()
	for i: int in 35:
		await _ticks(1)
	_check("return_to_menu_requested emitted", _menu_returned)

	story_scene.queue_free()
	await _ticks(3)


func _on_test_return_requested() -> void:
	_menu_returned = true


func _restore_backup() -> void:
	LocalizationManager.set_locale(_original_locale, false)
	if _had_backup:
		var f: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
		if f:
			f.store_buffer(_backup_bytes)
			f.close()
	elif FileAccess.file_exists(SaveManager.SAVE_PATH):
		DirAccess.remove_absolute(SaveManager.SAVE_PATH)
	SaveManager._is_loaded = false
	SaveManager.load_campaign_data()


func _check(label: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", label)
	failed = failed or not ok


func _ticks(n: int) -> void:
	for i: int in n:
		await get_tree().physics_frame
