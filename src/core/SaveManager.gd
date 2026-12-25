extends Node

## Singleton SaveManager
## Manages persistent save data for campaign progression, records, and unlocks.

signal campaign_save_updated()

const SAVE_PATH: String = "user://campaign_save.json"
const SAVE_VERSION: int = 1
const PLAYABLE_HERO_IDS: Array[String] = ["aron", "om_hami", "kemet", "butler", "mike", "muslan", "rin", "sunkibo"]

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

var _cached_save_data: Dictionary = {}
var _is_loaded: bool = false

func _ready() -> void:
	load_campaign_data()

## Cek apakah ada file save run campaign yang sedang berlangsung
func has_active_campaign() -> bool:
	if not _is_loaded:
		load_campaign_data()
	return bool(_cached_save_data.get("has_active_run", false))

## Dapatkan data active run yang tersimpan
func get_active_campaign() -> Dictionary:
	if not _is_loaded:
		load_campaign_data()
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
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_error("SaveManager: Gagal membuka file save untuk menulis: %d" % FileAccess.get_open_error())
		return false
	file.store_string(json_str)
	file.close()
	return true

func get_completed_heroes() -> Array[String]:
	if not _is_loaded:
		load_campaign_data()
	return _extract_completed_heroes(_cached_save_data)

func is_hero_completed(hero_id: String) -> bool:
	var key: String = hero_id.strip_edges().to_lower()
	return get_completed_heroes().has(key)

func get_completed_count() -> int:
	return get_completed_heroes().size()

func get_total_playable_heroes() -> int:
	return PLAYABLE_HERO_IDS.size()

func mark_hero_completed(hero_id: String) -> bool:
	if not _is_loaded:
		load_campaign_data()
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

## Simpan progres campaign saat ini
func save_campaign_progress(
	hero_id: String,
	difficulty: String,
	stage_idx: int,
	claimants: Array,
	stages: Array,
	dev_type: String = "keyboard_wasd",
	dev_id: int = -1
) -> bool:
	var preserved: Array[String] = get_completed_heroes()
	var date_dict: Dictionary = Time.get_datetime_dict_from_system()
	var formatted_time: String = "%04d-%02d-%02d %02d:%02d" % [
		date_dict.year, date_dict.month, date_dict.day,
		date_dict.hour, date_dict.minute
	]

	_cached_save_data = {
		"version": SAVE_VERSION,
		"has_active_run": true,
		"saved_at": formatted_time,
		"hero_id": hero_id,
		"difficulty": difficulty,
		"stage_index": stage_idx,
		"device_type": dev_type,
		"device_id": dev_id,
		"campaign_claimants": claimants.duplicate(),
		"campaign_stages": stages.duplicate(),
		"completed_heroes": preserved
	}

	if not _write_save_file():
		return false
	_is_loaded = true
	campaign_save_updated.emit()
	return true

## Bersihkan data active run (misal setelah tamat atau jika New Game dipilih)
func clear_campaign_save() -> bool:
	var preserved: Array[String] = get_completed_heroes()
	_cached_save_data = {
		"version": SAVE_VERSION,
		"has_active_run": false,
		"completed_heroes": preserved
	}
	if preserved.is_empty():
		if FileAccess.file_exists(SAVE_PATH):
			var err: Error = DirAccess.remove_absolute(SAVE_PATH)
			if err != OK and err != ERR_FILE_NOT_FOUND:
				_write_save_file()
	else:
		_write_save_file()
	_is_loaded = true
	campaign_save_updated.emit()
	return true

## Load data save dari disk
func load_campaign_data() -> Dictionary:
	_is_loaded = true
	if not FileAccess.file_exists(SAVE_PATH):
		_cached_save_data = {
			"version": SAVE_VERSION,
			"has_active_run": false,
			"completed_heroes": []
		}
		return _cached_save_data

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		_cached_save_data = { "has_active_run": false, "completed_heroes": [] }
		return _cached_save_data

	var content: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if parsed is Dictionary and parsed.has("has_active_run"):
		_cached_save_data = parsed
		_cached_save_data["completed_heroes"] = _extract_completed_heroes(_cached_save_data)
	else:
		_cached_save_data = { "has_active_run": false, "completed_heroes": [] }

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
