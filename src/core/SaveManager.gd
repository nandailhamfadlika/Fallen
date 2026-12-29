extends Node

## Singleton SaveManager
## Manages persistent save data (v2) for story progression, stars, Soul Coins,
## unlocked heroes, cutscene flags, purchase history, and legacy active run records.

signal campaign_save_updated()
signal economy_updated(total_stars: int, soul_coins: int)
signal hero_unlocked(hero_id: String)

const ProgressionData = preload("res://src/core/CampaignProgressionData.gd")

const SAVE_PATH: String = "user://campaign_save.json"
const SAVE_VERSION: int = 2
const PLAYABLE_HERO_IDS: Array[String] = ["aron", "om_hami", "kemet", "butler", "mike", "muslan", "rin", "sunkibo"]
const VALID_DIFFICULTIES: Array[String] = ["easy", "medium", "hard"]

# Metadata dictionary for characters
const HERO_METADATA: Dictionary = {
	"aron": {
		"name": "ARON",
		"title": "Speed Brawler",
		"portrait": "res://assets/ui/portraits/portrait_aron.png",
		"color": Color(0.2, 0.85, 1.0)
	},
	"om_hami": {
		"name": "OM HAMI",
		"title": "Cane Martial Zoner",
		"portrait": "res://assets/ui/portraits/portrait_om_hami.png",
		"color": Color(1.0, 0.78, 0.25)
	},
	"kemet": {
		"name": "KEMET",
		"title": "Claw Assassin",
		"portrait": "res://assets/ui/portraits/portrait_kemet.png",
		"color": Color(0.95, 0.35, 0.25)
	},
	"butler": {
		"name": "BUTLER",
		"title": "Cloth Flame Vanguard",
		"portrait": "res://assets/ui/portraits/portrait_butler.png",
		"color": Color(1.0, 0.82, 0.35)
	},
	"mike": {
		"name": "MIKE",
		"title": "College Chair Vanguard",
		"portrait": "res://assets/ui/portraits/portrait_mike.png",
		"color": Color(0.95, 0.65, 0.25)
	},
	"muslan": {
		"name": "MUSLAN",
		"title": "The Southern Troubadour",
		"portrait": "res://assets/ui/portraits/portrait_muslan.png",
		"color": Color(0.35, 0.7, 0.95)
	},
	"rin": {
		"name": "RIN",
		"title": "The Mystic Weaver",
		"portrait": "res://assets/ui/portraits/portrait_rin.png",
		"color": Color(0.95, 0.4, 0.65)
	},
	"sunkibo": {
		"name": "SUNKIBO",
		"title": "The Ignored Scion",
		"portrait": "res://assets/ui/portraits/portrait_sunkibo.png",
		"color": Color(0.9, 0.6, 0.2)
	},
	"the_first_fallen": {
		"name": "THE FIRST FALLEN",
		"title": "Ancient Sovereign",
		"portrait": "res://assets/ui/portraits/portrait_first_fallen.png",
		"color": Color(0.85, 0.2, 0.2)
	}
}

const STAGE_NAMES: Dictionary = {
	"temple_ruin": "Temple Ruin",
	"ruined_school": "Ruined Academy",
	"throne_room": "Obsidian Throne Room",
	"grand_velvet_lounge": "Grand Velvet Lounge",
	"mad_lab": "Mad Laboratory",
	"magic_waterfall": "Magic Waterfall",
	"wild_west": "Wild West Outpost",
	"heaven_secret": "Heaven Secret Realm",
	"rooftop": "Metropolis Rooftop"
}

var save_path: String = SAVE_PATH
var _cached_save_data: Dictionary = {}
var _is_loaded: bool = false

func _ready() -> void:
	load_campaign_data()

# ==============================================================================
# DEFAULT SCHEMA & MIGRATION
# ==============================================================================

func _make_default_rounds() -> Dictionary:
	var rounds: Dictionary = {}
	for r in range(1, ProgressionData.ROUNDS_PER_HERO + 1):
		rounds[str(r)] = {
			"cleared": false,
			"best_stars": 0,
			"best_time": -1.0
		}
	return rounds

func _make_default_hero_entry() -> Dictionary:
	return {
		"unlocked_round": 1,
		"prologue_seen": false,
		"preboss_seen": false,
		"epilogue_seen": false,
		"rounds": _make_default_rounds()
	}

func _make_default_save() -> Dictionary:
	var heroes: Dictionary = {}
	for h_id in PLAYABLE_HERO_IDS:
		heroes[h_id] = _make_default_hero_entry()
	return {
		"version": SAVE_VERSION,
		"has_active_run": false,
		"completed_heroes": [],
		"universal_prologue_seen": false,
		"purchased_stars": 0,
		"soul_coins": 0,
		"last_campaign_hero": "aron",
		"last_campaign_difficulty": "medium",
		"purchase_history": [],
		"pending_unlock_celebrations": [],
		"heroes": heroes
	}

func _ensure_save_loaded() -> void:
	if not _is_loaded:
		load_campaign_data()

func _ensure_schema_fields(data: Dictionary) -> void:
	if not data.has("has_active_run"):
		data["has_active_run"] = false
	data["completed_heroes"] = _extract_completed_heroes(data)
	if not data.has("universal_prologue_seen"):
		data["universal_prologue_seen"] = false
	if not data.has("purchased_stars"):
		data["purchased_stars"] = 0
	else:
		data["purchased_stars"] = maxi(0, int(data["purchased_stars"]))
	if not data.has("soul_coins"):
		data["soul_coins"] = 0
	else:
		data["soul_coins"] = maxi(0, int(data["soul_coins"]))

	var last_hero := str(data.get("last_campaign_hero", "aron")).strip_edges().to_lower()
	data["last_campaign_hero"] = last_hero if last_hero in PLAYABLE_HERO_IDS else "aron"

	var last_diff := str(data.get("last_campaign_difficulty", "medium")).strip_edges().to_lower()
	data["last_campaign_difficulty"] = last_diff if last_diff in VALID_DIFFICULTIES else "medium"

	if not (data.get("purchase_history", null) is Array):
		data["purchase_history"] = []
	data["pending_unlock_celebrations"] = _extract_pending_unlocks(data)

	if not (data.get("heroes", null) is Dictionary):
		data["heroes"] = {}

	for h_id in PLAYABLE_HERO_IDS:
		_ensure_hero_entry(h_id, data)

	data["version"] = SAVE_VERSION

func _ensure_hero_entry(hero_id: String, target_data: Dictionary = {}) -> Dictionary:
	var data: Dictionary = target_data if not target_data.is_empty() else _cached_save_data
	if not (data.get("heroes", null) is Dictionary):
		data["heroes"] = {}
	var heroes: Dictionary = data["heroes"]
	var key := hero_id.strip_edges().to_lower()
	if not (heroes.get(key, null) is Dictionary):
		heroes[key] = _make_default_hero_entry()
	var entry: Dictionary = heroes[key]

	entry["unlocked_round"] = clampi(int(entry.get("unlocked_round", 1)), 1, ProgressionData.ROUNDS_PER_HERO)
	entry["prologue_seen"] = bool(entry.get("prologue_seen", false))
	entry["preboss_seen"] = bool(entry.get("preboss_seen", false))
	entry["epilogue_seen"] = bool(entry.get("epilogue_seen", false))

	if not (entry.get("rounds", null) is Dictionary):
		entry["rounds"] = {}
	var rounds: Dictionary = entry["rounds"]
	for r in range(1, ProgressionData.ROUNDS_PER_HERO + 1):
		var rk := str(r)
		if not (rounds.get(rk, null) is Dictionary):
			rounds[rk] = {
				"cleared": false,
				"best_stars": 0,
				"best_time": -1.0
			}
		else:
			var rec: Dictionary = rounds[rk]
			rec["cleared"] = bool(rec.get("cleared", false))
			rec["best_stars"] = clampi(int(rec.get("best_stars", 0)), 0, ProgressionData.MAX_STARS_PER_ROUND)
			rec["best_time"] = float(rec.get("best_time", -1.0))
	return entry

func _migrate_v1_to_v2(data: Dictionary) -> void:
	_ensure_schema_fields(data)
	var completed: Array[String] = _extract_completed_heroes(data)
	for hero_id in completed:
		var entry: Dictionary = _ensure_hero_entry(hero_id, data)
		entry["unlocked_round"] = ProgressionData.ROUNDS_PER_HERO
		entry["epilogue_seen"] = true
		entry["prologue_seen"] = true
		entry["preboss_seen"] = true
		var rounds: Dictionary = entry["rounds"]
		for r in range(1, ProgressionData.ROUNDS_PER_HERO + 1):
			var rec: Dictionary = rounds[str(r)]
			rec["cleared"] = true
			if int(rec.get("best_stars", 0)) < 1:
				rec["best_stars"] = 1
	data["version"] = SAVE_VERSION

func _format_timestamp() -> String:
	var date_dict: Dictionary = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d" % [
		date_dict.year, date_dict.month, date_dict.day,
		date_dict.hour, date_dict.minute
	]

# ==============================================================================
# PROGRESSION, STARS & ECONOMY API
# ==============================================================================

func get_hero_earned_stars(hero_id: String) -> int:
	_ensure_save_loaded()
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return 0
	var entry: Dictionary = _ensure_hero_entry(key)
	var rounds: Dictionary = entry["rounds"]
	var total := 0
	for r in range(1, ProgressionData.ROUNDS_PER_HERO + 1):
		var rec: Dictionary = rounds.get(str(r), {})
		total += clampi(int(rec.get("best_stars", 0)), 0, ProgressionData.MAX_STARS_PER_ROUND)
	return total

func get_total_earned_stars() -> int:
	_ensure_save_loaded()
	var total := 0
	for h_id in PLAYABLE_HERO_IDS:
		total += get_hero_earned_stars(h_id)
	return total

func get_purchased_stars() -> int:
	_ensure_save_loaded()
	return maxi(0, int(_cached_save_data.get("purchased_stars", 0)))

func get_total_stars() -> int:
	return get_total_earned_stars() + get_purchased_stars()

func get_soul_coins() -> int:
	_ensure_save_loaded()
	return maxi(0, int(_cached_save_data.get("soul_coins", 0)))

func get_hero_unlock_requirement(hero_id: String) -> int:
	return ProgressionData.get_hero_unlock_requirement(hero_id)

func is_hero_story_unlocked(hero_id: String) -> bool:
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return false
	var req := get_hero_unlock_requirement(key)
	return get_total_stars() >= req

func _snapshot_unlocked_heroes() -> Dictionary:
	var snap: Dictionary = {}
	for h_id in PLAYABLE_HERO_IDS:
		snap[h_id] = is_hero_story_unlocked(h_id)
	return snap

func _detect_newly_unlocked_heroes(before_snap: Dictionary) -> Array[String]:
	var unlocked_now: Array[String] = []
	for h_id in PLAYABLE_HERO_IDS:
		var was_unlocked := bool(before_snap.get(h_id, false))
		if not was_unlocked and is_hero_story_unlocked(h_id):
			unlocked_now.append(h_id)
	return unlocked_now

func _extract_pending_unlocks(data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var raw: Variant = data.get("pending_unlock_celebrations", [])
	if raw is Array:
		for item: Variant in raw:
			var hero_key: String = str(item).strip_edges().to_lower()
			if hero_key in PLAYABLE_HERO_IDS and not result.has(hero_key):
				result.append(hero_key)
	return result

func _queue_pending_unlocks(newly_unlocked: Array[String]) -> void:
	if newly_unlocked.is_empty():
		return
	var pending: Array[String] = _extract_pending_unlocks(_cached_save_data)
	for h_id in newly_unlocked:
		var key := h_id.strip_edges().to_lower()
		if key in PLAYABLE_HERO_IDS and not pending.has(key):
			pending.append(key)
	_cached_save_data["pending_unlock_celebrations"] = pending

func get_pending_unlock_celebrations() -> Array[String]:
	_ensure_save_loaded()
	return _extract_pending_unlocks(_cached_save_data)

func consume_pending_unlock_celebrations() -> Array[String]:
	_ensure_save_loaded()
	var pending: Array[String] = _extract_pending_unlocks(_cached_save_data)
	if not pending.is_empty():
		_cached_save_data["pending_unlock_celebrations"] = []
		_write_save_file()
		campaign_save_updated.emit()
	return pending

func get_next_locked_hero_info() -> Dictionary:
	var cur_stars := get_total_stars()
	for h_id in ProgressionData.STORY_HERO_ORDER:
		var req := get_hero_unlock_requirement(h_id)
		if cur_stars < req:
			return {
				"has_locked": true,
				"hero_id": h_id,
				"required_stars": req,
				"current_stars": cur_stars,
				"missing_stars": req - cur_stars
			}
	return {
		"has_locked": false,
		"hero_id": "",
		"required_stars": 0,
		"current_stars": cur_stars,
		"missing_stars": 0
	}

func get_hero_unlocked_round(hero_id: String) -> int:
	_ensure_save_loaded()
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return 1
	var entry: Dictionary = _ensure_hero_entry(key)
	return clampi(int(entry.get("unlocked_round", 1)), 1, ProgressionData.ROUNDS_PER_HERO)

func get_round_record(hero_id: String, round_idx: int) -> Dictionary:
	_ensure_save_loaded()
	var key := hero_id.strip_edges().to_lower()
	var r_clamped := clampi(round_idx, 1, ProgressionData.ROUNDS_PER_HERO)
	if not (key in PLAYABLE_HERO_IDS):
		return {"cleared": false, "best_stars": 0, "best_time": -1.0}
	var entry: Dictionary = _ensure_hero_entry(key)
	var rounds: Dictionary = entry["rounds"]
	var rec: Dictionary = rounds.get(str(r_clamped), {"cleared": false, "best_stars": 0, "best_time": -1.0})
	return rec.duplicate(true)

func get_last_campaign_hero() -> String:
	_ensure_save_loaded()
	var h := str(_cached_save_data.get("last_campaign_hero", "aron")).strip_edges().to_lower()
	return h if h in PLAYABLE_HERO_IDS else "aron"

func set_last_campaign_hero(hero_id: String) -> void:
	_ensure_save_loaded()
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return
	_cached_save_data["last_campaign_hero"] = key
	_write_save_file()
	campaign_save_updated.emit()

func get_last_campaign_difficulty() -> String:
	_ensure_save_loaded()
	var d := str(_cached_save_data.get("last_campaign_difficulty", "medium")).strip_edges().to_lower()
	return d if d in VALID_DIFFICULTIES else "medium"

func set_last_campaign_difficulty(diff: String) -> void:
	_ensure_save_loaded()
	var d := diff.strip_edges().to_lower()
	if not (d in VALID_DIFFICULTIES):
		return
	_cached_save_data["last_campaign_difficulty"] = d
	_write_save_file()
	campaign_save_updated.emit()

func is_cutscene_seen(hero_id: String, kind: String) -> bool:
	_ensure_save_loaded()
	var k := kind.strip_edges().to_lower()
	if k == "universal_prologue":
		return bool(_cached_save_data.get("universal_prologue_seen", false))
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return false
	var entry: Dictionary = _ensure_hero_entry(key)
	match k:
		"prologue":
			return bool(entry.get("prologue_seen", false))
		"preboss":
			return bool(entry.get("preboss_seen", false))
		"epilogue":
			return bool(entry.get("epilogue_seen", false))
		_:
			return false

func mark_cutscene_seen(hero_id: String, kind: String) -> void:
	_ensure_save_loaded()
	var k := kind.strip_edges().to_lower()
	if k == "universal_prologue":
		_cached_save_data["universal_prologue_seen"] = true
		_write_save_file()
		campaign_save_updated.emit()
		return
	var key := hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return
	var entry: Dictionary = _ensure_hero_entry(key)
	match k:
		"prologue":
			entry["prologue_seen"] = true
		"preboss":
			entry["preboss_seen"] = true
		"epilogue":
			entry["epilogue_seen"] = true
		_:
			return
	_write_save_file()
	campaign_save_updated.emit()

func record_campaign_round_result(
	hero_id: String,
	round_idx: int,
	won: bool,
	stars: int,
	elapsed_sec: float
) -> Dictionary:
	_ensure_save_loaded()
	var key := hero_id.strip_edges().to_lower()
	var r_idx := clampi(round_idx, 1, ProgressionData.ROUNDS_PER_HERO)
	var is_boss := (r_idx >= ProgressionData.ROUNDS_PER_HERO)

	if not (key in PLAYABLE_HERO_IDS):
		return {
			"won": won,
			"stars_earned": 0,
			"prev_best_stars": 0,
			"new_best": false,
			"coins_awarded": 0,
			"is_first_clear": false,
			"newly_unlocked_round": 0,
			"newly_unlocked_heroes": [],
			"total_stars": get_total_stars(),
			"soul_coins": get_soul_coins()
		}

	var before_unlocked := _snapshot_unlocked_heroes()
	var entry: Dictionary = _ensure_hero_entry(key)
	var rounds: Dictionary = entry["rounds"]
	var rec: Dictionary = rounds[str(r_idx)]

	var prev_cleared := bool(rec.get("cleared", false))
	var prev_best_stars := clampi(int(rec.get("best_stars", 0)), 0, ProgressionData.MAX_STARS_PER_ROUND)
	var prev_best_time := float(rec.get("best_time", -1.0))

	var is_first_clear := won and (not prev_cleared)
	var stars_earned := clampi(stars, 1, ProgressionData.MAX_STARS_PER_ROUND) if won else 0
	var new_best := false
	var newly_unlocked_round := 0

	if won:
		rec["cleared"] = true
		if stars_earned > prev_best_stars:
			rec["best_stars"] = stars_earned
			new_best = true
		if elapsed_sec >= 0.0 and (prev_best_time < 0.0 or elapsed_sec < prev_best_time):
			rec["best_time"] = elapsed_sec

		var prev_unlocked_round := int(entry.get("unlocked_round", 1))
		if r_idx < ProgressionData.ROUNDS_PER_HERO and prev_unlocked_round < r_idx + 1:
			entry["unlocked_round"] = r_idx + 1
			newly_unlocked_round = r_idx + 1

		if is_boss:
			var completed: Array[String] = _extract_completed_heroes(_cached_save_data)
			if not completed.has(key):
				completed.append(key)
				_cached_save_data["completed_heroes"] = completed

	var coins_awarded := ProgressionData.compute_coin_reward(won, stars_earned, is_first_clear, is_boss)
	_cached_save_data["soul_coins"] = get_soul_coins() + coins_awarded
	_cached_save_data["version"] = SAVE_VERSION

	var newly_unlocked_heroes := _detect_newly_unlocked_heroes(before_unlocked)
	_queue_pending_unlocks(newly_unlocked_heroes)
	_write_save_file()

	var total_stars := get_total_stars()
	var soul_coins := get_soul_coins()
	campaign_save_updated.emit()
	economy_updated.emit(total_stars, soul_coins)
	for unlocked_id in newly_unlocked_heroes:
		hero_unlocked.emit(unlocked_id)

	return {
		"won": won,
		"stars_earned": stars_earned,
		"prev_best_stars": prev_best_stars,
		"new_best": new_best,
		"coins_awarded": coins_awarded,
		"is_first_clear": is_first_clear,
		"newly_unlocked_round": newly_unlocked_round,
		"newly_unlocked_heroes": newly_unlocked_heroes,
		"total_stars": total_stars,
		"soul_coins": soul_coins
	}

func buy_stars_with_coins(offer_id: String) -> Dictionary:
	_ensure_save_loaded()
	var offer: Dictionary = ProgressionData.get_coin_offer(offer_id)
	if offer.is_empty():
		return {
			"ok": false,
			"error": "INVALID_OFFER",
			"stars_added": 0,
			"coin_cost": 0,
			"total_stars": get_total_stars(),
			"soul_coins": get_soul_coins(),
			"newly_unlocked_heroes": []
		}

	var coin_cost := int(offer.get("coin_cost", 0))
	var stars_added := int(offer.get("stars", 0))
	var cur_coins := get_soul_coins()
	if cur_coins < coin_cost:
		return {
			"ok": false,
			"error": "INSUFFICIENT_COINS",
			"stars_added": 0,
			"coin_cost": coin_cost,
			"total_stars": get_total_stars(),
			"soul_coins": cur_coins,
			"newly_unlocked_heroes": []
		}

	var before_unlocked := _snapshot_unlocked_heroes()
	_cached_save_data["soul_coins"] = cur_coins - coin_cost
	_cached_save_data["purchased_stars"] = get_purchased_stars() + stars_added

	var history: Array = _cached_save_data.get("purchase_history", [])
	history.append({
		"id": offer_id,
		"label": str(offer.get("title_en", offer_id)),
		"stars": stars_added,
		"price_display": "%d Coins" % coin_cost,
		"method": "SOUL_COINS",
		"timestamp": _format_timestamp()
	})
	_cached_save_data["purchase_history"] = history
	_cached_save_data["version"] = SAVE_VERSION

	var newly_unlocked_heroes := _detect_newly_unlocked_heroes(before_unlocked)
	_queue_pending_unlocks(newly_unlocked_heroes)
	_write_save_file()

	var total_stars := get_total_stars()
	var soul_coins := get_soul_coins()
	campaign_save_updated.emit()
	economy_updated.emit(total_stars, soul_coins)
	for unlocked_id in newly_unlocked_heroes:
		hero_unlocked.emit(unlocked_id)

	return {
		"ok": true,
		"error": "",
		"stars_added": stars_added,
		"coin_cost": coin_cost,
		"total_stars": total_stars,
		"soul_coins": soul_coins,
		"newly_unlocked_heroes": newly_unlocked_heroes
	}

func buy_stars_iap_mock(pack_id: String, payment_method: String = "QRIS") -> Dictionary:
	_ensure_save_loaded()
	var pack: Dictionary = ProgressionData.get_iap_package(pack_id)
	if pack.is_empty():
		return {
			"ok": false,
			"error": "INVALID_PACKAGE",
			"stars_added": 0,
			"price_display": "",
			"total_stars": get_total_stars(),
			"soul_coins": get_soul_coins(),
			"newly_unlocked_heroes": []
		}

	var stars_added := int(pack.get("stars", 0))
	var price_display := str(pack.get("price_idr", ""))
	var before_unlocked := _snapshot_unlocked_heroes()
	_cached_save_data["purchased_stars"] = get_purchased_stars() + stars_added

	var history: Array = _cached_save_data.get("purchase_history", [])
	history.append({
		"id": pack_id,
		"label": str(pack.get("title_en", pack_id)),
		"stars": stars_added,
		"price_display": price_display,
		"method": payment_method,
		"timestamp": _format_timestamp()
	})
	_cached_save_data["purchase_history"] = history
	_cached_save_data["version"] = SAVE_VERSION

	var newly_unlocked_heroes := _detect_newly_unlocked_heroes(before_unlocked)
	_queue_pending_unlocks(newly_unlocked_heroes)
	_write_save_file()

	var total_stars := get_total_stars()
	var soul_coins := get_soul_coins()
	campaign_save_updated.emit()
	economy_updated.emit(total_stars, soul_coins)
	for unlocked_id in newly_unlocked_heroes:
		hero_unlocked.emit(unlocked_id)

	return {
		"ok": true,
		"error": "",
		"stars_added": stars_added,
		"price_display": price_display,
		"total_stars": total_stars,
		"soul_coins": soul_coins,
		"newly_unlocked_heroes": newly_unlocked_heroes
	}

func get_purchase_history() -> Array:
	_ensure_save_loaded()
	var raw: Variant = _cached_save_data.get("purchase_history", [])
	return (raw as Array).duplicate(true) if raw is Array else []

func reset_all_story_progress() -> bool:
	_cached_save_data = _make_default_save()
	var ok := _write_save_file()
	_is_loaded = true
	campaign_save_updated.emit()
	economy_updated.emit(0, 0)
	return ok

# ==============================================================================
# LEGACY ACTIVE RUN & COMPLETED HEROES API (BACKWARDS COMPATIBLE)
# ==============================================================================

## Cek apakah ada file save run campaign yang sedang berlangsung
func has_active_campaign() -> bool:
	_ensure_save_loaded()
	return bool(_cached_save_data.get("has_active_run", false))

## Dapatkan data active run yang tersimpan
func get_active_campaign() -> Dictionary:
	_ensure_save_loaded()
	return _cached_save_data.duplicate(true)

func _extract_completed_heroes(data: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var raw: Variant = data.get("completed_heroes", [])
	if raw is Array:
		for item: Variant in raw:
			var hero_key: String = str(item).strip_edges().to_lower()
			if hero_key in PLAYABLE_HERO_IDS and not result.has(hero_key):
				result.append(hero_key)
	return result

func _write_save_file() -> bool:
	var json_str: String = JSON.stringify(_cached_save_data, "\t")
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		push_error("SaveManager: Gagal membuka file save untuk menulis: %d" % FileAccess.get_open_error())
		return false
	file.store_string(json_str)
	file.close()
	return true

func get_completed_heroes() -> Array[String]:
	_ensure_save_loaded()
	return _extract_completed_heroes(_cached_save_data)

func is_hero_completed(hero_id: String) -> bool:
	var key: String = hero_id.strip_edges().to_lower()
	return get_completed_heroes().has(key)

func get_completed_count() -> int:
	return get_completed_heroes().size()

func get_total_playable_heroes() -> int:
	return PLAYABLE_HERO_IDS.size()

func mark_hero_completed(hero_id: String) -> bool:
	_ensure_save_loaded()
	var key: String = hero_id.strip_edges().to_lower()
	if not (key in PLAYABLE_HERO_IDS):
		return false
	var completed: Array[String] = _extract_completed_heroes(_cached_save_data)
	if completed.has(key):
		return true
	completed.append(key)
	_cached_save_data["version"] = SAVE_VERSION
	if not _cached_save_data.has("has_active_run"):
		_cached_save_data["has_active_run"] = false
	_cached_save_data["completed_heroes"] = completed
	var ok: bool = _write_save_file()
	if ok:
		_is_loaded = true
		campaign_save_updated.emit()
	return ok

## Simpan progres campaign saat ini (preserving v2 heroes/stars/coins/history)
func save_campaign_progress(
	hero_id: String,
	difficulty: String,
	stage_idx: int,
	claimants: Array,
	stages: Array,
	dev_type: String = "keyboard_wasd",
	dev_id: int = -1
) -> bool:
	_ensure_save_loaded()
	_ensure_schema_fields(_cached_save_data)
	_cached_save_data["version"] = SAVE_VERSION
	_cached_save_data["has_active_run"] = true
	_cached_save_data["saved_at"] = _format_timestamp()
	_cached_save_data["hero_id"] = hero_id
	_cached_save_data["difficulty"] = difficulty
	_cached_save_data["stage_index"] = stage_idx
	_cached_save_data["device_type"] = dev_type
	_cached_save_data["device_id"] = dev_id
	_cached_save_data["campaign_claimants"] = claimants.duplicate()
	_cached_save_data["campaign_stages"] = stages.duplicate()
	_cached_save_data["last_campaign_hero"] = hero_id if hero_id in PLAYABLE_HERO_IDS else get_last_campaign_hero()
	_cached_save_data["last_campaign_difficulty"] = difficulty if difficulty in VALID_DIFFICULTIES else get_last_campaign_difficulty()

	if not _write_save_file():
		return false
	_is_loaded = true
	campaign_save_updated.emit()
	return true

## Bersihkan data active run (preserving v2 heroes/stars/coins/history/completed_heroes)
func clear_campaign_save() -> bool:
	_ensure_save_loaded()
	_ensure_schema_fields(_cached_save_data)
	_cached_save_data["version"] = SAVE_VERSION
	_cached_save_data["has_active_run"] = false
	for k in ["saved_at", "hero_id", "difficulty", "stage_index", "device_type", "device_id", "campaign_claimants", "campaign_stages"]:
		_cached_save_data.erase(k)
	_write_save_file()
	_is_loaded = true
	campaign_save_updated.emit()
	return true

## Load data save dari disk (with automatic v1 -> v2 migration)
func load_campaign_data() -> Dictionary:
	_is_loaded = true
	if not FileAccess.file_exists(save_path):
		_cached_save_data = _make_default_save()
		return _cached_save_data

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if not file:
		_cached_save_data = _make_default_save()
		return _cached_save_data

	var content: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if parsed is Dictionary:
		_cached_save_data = parsed
		var ver := int(_cached_save_data.get("version", 1))
		if ver < SAVE_VERSION or not (_cached_save_data.get("heroes", null) is Dictionary):
			_migrate_v1_to_v2(_cached_save_data)
			_write_save_file()
		else:
			_ensure_schema_fields(_cached_save_data)
	else:
		_cached_save_data = _make_default_save()

	return _cached_save_data

## Helper untuk mendapatkan metadata visual Hero
func get_hero_meta(hero_id: String) -> Dictionary:
	if HERO_METADATA.has(hero_id):
		return HERO_METADATA[hero_id]
	return {
		"name": hero_id.to_upper(),
		"title": "Challenger",
		"portrait": "res://assets/ui/portraits/portrait_aron.png",
		"color": Color.WHITE
	}

## Helper nama panggung
func get_stage_display_name(stage_key: String) -> String:
	if stage_key == "throne_platform":
		stage_key = "ruined_school"
	return STAGE_NAMES.get(stage_key, stage_key.capitalize())
