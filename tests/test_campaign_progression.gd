extends SceneTree

## Headless unit tests for Phase 1 Campaign Progression, SaveManager v2,
## star thresholds, coin rewards, dual-economy Star Shop, and v1->v2 migration.

const ProgressionData = preload("res://src/core/CampaignProgressionData.gd")
const SaveManagerScript = preload("res://src/core/SaveManager.gd")

const TEMP_SAVE_PATH := "user://test_campaign_save_tmp.json"
const TEMP_V1_PATH := "user://test_campaign_save_v1_tmp.json"

var _passed: int = 0
var _failed: int = 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + msg)

func _cleanup_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _make_temp_save_manager(path: String) -> Node:
	var sm: Node = SaveManagerScript.new()
	sm.save_path = path
	sm.load_campaign_data()
	return sm

func _init() -> void:
	_test_roster_uniqueness()
	_test_star_thresholds()
	_test_coin_rewards()
	_test_unlock_thresholds_and_high_water()
	_test_dual_economy_and_history()
	_test_pending_unlock_celebrations()
	_test_v1_to_v2_migration()

	_cleanup_file(TEMP_SAVE_PATH)
	_cleanup_file(TEMP_V1_PATH)

	print("TEST SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		quit(1)
	else:
		print("PASS")
		quit(0)

func _test_roster_uniqueness() -> void:
	var heroes := ProgressionData.STORY_HERO_ORDER
	_assert(heroes.size() == 8, "Should have 8 story heroes")
	for h in heroes:
		var rounds: Array[Dictionary] = ProgressionData.get_hero_rounds(h)
		_assert(rounds.size() == 8, "%s should have 8 rounds" % h)
		var seen_opps: Dictionary = {}
		var seen_stages: Dictionary = {}
		for i in range(7):
			var r: Dictionary = rounds[i]
			var opp := str(r["opponent_id"])
			var st := str(r["stage_id"])
			_assert(int(r["round_index"]) == i + 1, "%s round index %d" % [h, i + 1])
			_assert(not bool(r["is_boss"]), "%s round %d should not be boss" % [h, i + 1])
			_assert(opp != h, "%s must not fight self" % h)
			_assert(not seen_opps.has(opp), "%s duplicate opponent %s" % [h, opp])
			_assert(not seen_stages.has(st), "%s duplicate stage %s" % [h, st])
			_assert(st != "throne_room", "%s non-boss stage must not be throne_room" % h)
			seen_opps[opp] = true
			seen_stages[st] = true
		var boss_r: Dictionary = rounds[7]
		_assert(int(boss_r["round_index"]) == 8, "%s boss round index should be 8" % h)
		_assert(str(boss_r["opponent_id"]) == "the_first_fallen", "%s round 8 opponent should be the_first_fallen" % h)
		_assert(str(boss_r["stage_id"]) == "throne_room", "%s round 8 stage should be throne_room" % h)
		_assert(bool(boss_r["is_boss"]), "%s round 8 is_boss should be true" % h)

	# Determinism check
	var a1 := ProgressionData.get_hero_rounds("aron")
	var a2 := ProgressionData.get_hero_rounds("aron")
	_assert(a1 == a2, "get_hero_rounds must be deterministic")

func _test_star_thresholds() -> void:
	# Normal rounds (1..7)
	_assert(ProgressionData.evaluate_round_stars(1, 40.0, 80.0, false) == 3, "normal 40.0s remaining -> 3*")
	_assert(ProgressionData.evaluate_round_stars(1, 39.9, 80.1, false) == 2, "normal 39.9s remaining -> 2*")
	_assert(ProgressionData.evaluate_round_stars(1, 30.0, 90.0, false) == 2, "normal 30.0s remaining -> 2*")
	_assert(ProgressionData.evaluate_round_stars(1, 29.9, 90.1, false) == 1, "normal 29.9s remaining -> 1*")
	_assert(ProgressionData.evaluate_round_stars(7, 99.0, 21.0, true) == 1, "normal sudden death -> 1*")
	# Boss round (8)
	_assert(ProgressionData.evaluate_round_stars(8, 0.0, 120.0, false) == 3, "boss 120.0s elapsed -> 3*")
	_assert(ProgressionData.evaluate_round_stars(8, 0.0, 120.1, false) == 2, "boss 120.1s elapsed -> 2*")
	_assert(ProgressionData.evaluate_round_stars(8, 0.0, 170.0, false) == 2, "boss 170.0s elapsed -> 2*")
	_assert(ProgressionData.evaluate_round_stars(8, 0.0, 170.1, false) == 1, "boss 170.1s elapsed -> 1*")

func _test_coin_rewards() -> void:
	_assert(ProgressionData.compute_coin_reward(false, 0, false, false) == 15, "loss -> 15 coins")
	_assert(ProgressionData.compute_coin_reward(false, 3, true, true) == 15, "boss loss -> 15 coins")
	_assert(ProgressionData.compute_coin_reward(true, 1, false, false) == 50, "repeat 1* -> 50")
	_assert(ProgressionData.compute_coin_reward(true, 2, false, false) == 80, "repeat 2* -> 80")
	_assert(ProgressionData.compute_coin_reward(true, 3, false, false) == 120, "repeat 3* -> 120")
	_assert(ProgressionData.compute_coin_reward(true, 3, true, false) == 170, "first clear 3* -> 170")
	_assert(ProgressionData.compute_coin_reward(true, 3, true, true) == 250, "boss first clear 3* -> 250")
	_assert(ProgressionData.compute_coin_reward(true, 2, false, true) == 160, "boss repeat 2* -> 160")

func _test_unlock_thresholds_and_high_water() -> void:
	_cleanup_file(TEMP_SAVE_PATH)
	var sm := _make_temp_save_manager(TEMP_SAVE_PATH)

	_assert(sm.is_hero_story_unlocked("aron"), "aron unlocked at 0*")
	_assert(not sm.is_hero_story_unlocked("om_hami"), "om_hami locked at 0*")
	var next_info: Dictionary = sm.get_next_locked_hero_info()
	_assert(bool(next_info["has_locked"]) and str(next_info["hero_id"]) == "om_hami" and int(next_info["missing_stars"]) == 18, "next locked should be om_hami needing 18*")

	# Clear rounds 1..6 with 3* each -> 18* unlocks om_hami
	var om_unlocked := false
	for r in range(1, 7):
		var res: Dictionary = sm.record_campaign_round_result("aron", r, true, 3, 60.0)
		_assert(bool(res["is_first_clear"]), "round %d first clear" % r)
		_assert(bool(res["new_best"]), "round %d new best" % r)
		_assert(int(res["newly_unlocked_round"]) == r + 1, "round %d unlocks %d" % [r, r + 1])
		if r == 6:
			om_unlocked = (res["newly_unlocked_heroes"] as Array).has("om_hami")
	_assert(om_unlocked, "reaching 18* should unlock om_hami")
	_assert(sm.get_hero_earned_stars("aron") == 18, "aron earned stars should be 18")
	_assert(sm.get_total_stars() == 18, "total stars should be 18")
	_assert(sm.is_hero_story_unlocked("om_hami"), "om_hami now unlocked")

	# High-water check: replaying round 1 with 1* and slower time must NOT lower best_stars/best_time
	var replay: Dictionary = sm.record_campaign_round_result("aron", 1, true, 1, 95.0)
	_assert(not bool(replay["new_best"]), "lower star replay must not be new_best")
	_assert(not bool(replay["is_first_clear"]), "replay must not be first_clear")
	var rec1: Dictionary = sm.get_round_record("aron", 1)
	_assert(int(rec1["best_stars"]) == 3, "best_stars preserved at 3")
	_assert(is_equal_approx(float(rec1["best_time"]), 60.0), "best_time preserved at 60.0")

	# Cutscene flags & last hero/difficulty
	_assert(not sm.is_cutscene_seen("aron", "prologue"), "prologue initially unseen")
	sm.mark_cutscene_seen("aron", "prologue")
	_assert(sm.is_cutscene_seen("aron", "prologue"), "prologue marked seen")
	sm.set_last_campaign_hero("om_hami")
	sm.set_last_campaign_difficulty("hard")
	_assert(sm.get_last_campaign_hero() == "om_hami", "last hero persisted")
	_assert(sm.get_last_campaign_difficulty() == "hard", "last diff persisted")

	# Persistence reload check
	var sm2 := _make_temp_save_manager(TEMP_SAVE_PATH)
	_assert(sm2.get_total_stars() == 18, "total stars persisted across reload")
	_assert(sm2.get_hero_unlocked_round("aron") == 7, "unlocked_round persisted at 7")
	_assert(sm2.is_cutscene_seen("aron", "prologue"), "prologue flag persisted")
	sm.free()
	sm2.free()

func _test_dual_economy_and_history() -> void:
	_cleanup_file(TEMP_SAVE_PATH)
	var sm := _make_temp_save_manager(TEMP_SAVE_PATH)

	# Insufficient coins check
	var fail_buy: Dictionary = sm.buy_stars_with_coins("coin_star_1")
	_assert(not bool(fail_buy["ok"]) and str(fail_buy["error"]) == "INSUFFICIENT_COINS", "buy fails with insufficient coins")

	# Earn 170 coins from first-clear 3* on round 1
	sm.record_campaign_round_result("aron", 1, true, 3, 55.0)
	_assert(sm.get_soul_coins() == 170, "coins after 1st clear 3* should be 170")

	# Buy +1 star (150 coins)
	var coin_buy: Dictionary = sm.buy_stars_with_coins("coin_star_1")
	_assert(bool(coin_buy["ok"]), "coin_star_1 purchase succeeds")
	_assert(sm.get_soul_coins() == 20, "coins deducted to 20")
	_assert(sm.get_purchased_stars() == 1, "purchased_stars == 1")
	_assert(sm.get_total_stars() == 4, "total_stars == 3 earned + 1 purchased")

	# Mock IAP Sovereign All-Stories Pass (+126 stars) unlocks ALL remaining heroes
	var iap: Dictionary = sm.buy_stars_iap_mock("iap_sovereign", "QRIS")
	_assert(bool(iap["ok"]), "iap_sovereign succeeds")
	_assert((iap["newly_unlocked_heroes"] as Array).size() == 7, "all 7 locked heroes unlocked by sovereign pass")
	for h in ProgressionData.STORY_HERO_ORDER:
		_assert(sm.is_hero_story_unlocked(h), "%s unlocked after sovereign pass" % h)
	var next_none: Dictionary = sm.get_next_locked_hero_info()
	_assert(not bool(next_none["has_locked"]), "no locked heroes remaining")

	# History check
	var hist: Array = sm.get_purchase_history()
	_assert(hist.size() == 2, "purchase history has 2 entries")
	_assert(str(hist[0]["method"]) == "SOUL_COINS", "first purchase via SOUL_COINS")
	_assert(str(hist[1]["method"]) == "QRIS", "second purchase via QRIS")

	# Reset check
	sm.reset_all_story_progress()
	_assert(sm.get_total_stars() == 0 and sm.get_soul_coins() == 0 and sm.get_purchase_history().is_empty(), "reset clears progress/economy/history")
	sm.free()

func _test_pending_unlock_celebrations() -> void:
	_cleanup_file(TEMP_SAVE_PATH)
	var sm := _make_temp_save_manager(TEMP_SAVE_PATH)

	_assert(sm.get_pending_unlock_celebrations().is_empty(), "pending unlocks initially empty")

	# Unlock om_hami via earned stars (6 rounds x 3* = 18*)
	for r in range(1, 7):
		sm.record_campaign_round_result("aron", r, true, 3, 60.0)
	var pending: Array[String] = sm.get_pending_unlock_celebrations()
	_assert(pending.size() == 1 and pending[0] == "om_hami", "om_hami queued in pending_unlock_celebrations")

	# Reload from disk and verify persistence
	var sm2 := _make_temp_save_manager(TEMP_SAVE_PATH)
	var reloaded_pending: Array[String] = sm2.get_pending_unlock_celebrations()
	_assert(reloaded_pending.size() == 1 and reloaded_pending[0] == "om_hami", "pending unlocks survive reload")

	# Consume clears persistently
	var consumed: Array[String] = sm2.consume_pending_unlock_celebrations()
	_assert(consumed.size() == 1 and consumed[0] == "om_hami", "consume returns om_hami")
	_assert(sm2.get_pending_unlock_celebrations().is_empty(), "pending empty immediately after consume")
	var sm3 := _make_temp_save_manager(TEMP_SAVE_PATH)
	_assert(sm3.get_pending_unlock_celebrations().is_empty(), "pending remains empty after reload")

	# Mock IAP queues all remaining newly unlocked heroes without duplicates
	sm3.buy_stars_iap_mock("iap_sovereign", "QRIS")
	var iap_pending: Array[String] = sm3.get_pending_unlock_celebrations()
	_assert(iap_pending.size() == 6, "sovereign pass queues remaining 6 locked heroes")
	_assert(not iap_pending.has("om_hami"), "already-unlocked om_hami not re-queued")

	# Reset clears pending unlocks
	sm3.reset_all_story_progress()
	_assert(sm3.get_pending_unlock_celebrations().is_empty(), "reset clears pending unlocks")

	sm.free()
	sm2.free()
	sm3.free()

func _test_v1_to_v2_migration() -> void:
	_cleanup_file(TEMP_V1_PATH)
	var v1_data := {
		"version": 1,
		"has_active_run": false,
		"completed_heroes": ["aron"]
	}
	var f := FileAccess.open(TEMP_V1_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(v1_data, "\t"))
	f.close()

	var sm := _make_temp_save_manager(TEMP_V1_PATH)
	_assert(sm.is_hero_completed("aron"), "v1 completed aron preserved")
	_assert(sm.get_hero_unlocked_round("aron") == 8, "migrated aron unlocks rounds 1..8")
	_assert(sm.is_cutscene_seen("aron", "epilogue"), "migrated aron epilogue_seen=true")
	_assert(sm.get_hero_earned_stars("aron") == 8, "migrated aron gets >=1* on all 8 rounds (total 8*)")
	for r in range(1, 9):
		var rec: Dictionary = sm.get_round_record("aron", r)
		_assert(bool(rec["cleared"]) and int(rec["best_stars"]) >= 1, "migrated aron round %d cleared with >=1*" % r)
	_assert(not sm.is_hero_completed("om_hami") and sm.get_hero_unlocked_round("om_hami") == 1, "uncompleted hero stays at round 1")
	sm.free()
