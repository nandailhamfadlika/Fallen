class_name CampaignProgressionData
extends RefCounted

## Static progression rules, deterministic 8-round story journeys,
## star thresholds, Soul Coin rewards, and Star Shop packages.

const STORY_HERO_ORDER: Array[String] = [
	"aron",
	"om_hami",
	"kemet",
	"butler",
	"mike",
	"muslan",
	"rin",
	"sunkibo"
]

const NON_BOSS_STAGES: Array[String] = [
	"temple_ruin",
	"rooftop",
	"wild_west",
	"mad_lab",
	"magic_waterfall",
	"ruined_school",
	"grand_velvet_lounge",
	"heaven_secret"
]

const HERO_STAR_REQUIREMENTS: Dictionary = {
	"aron": 0,
	"om_hami": 18,
	"kemet": 36,
	"butler": 54,
	"mike": 72,
	"muslan": 90,
	"rin": 108,
	"sunkibo": 126
}

const ROUNDS_PER_HERO: int = 8
const MAX_STARS_PER_ROUND: int = 3
const MAX_STARS_PER_HERO: int = 24
const MAX_TOTAL_EARNED_STARS: int = 192

const NORMAL_3_STAR_MIN_REMAINING: float = 40.0
const NORMAL_2_STAR_MIN_REMAINING: float = 30.0
const BOSS_3_STAR_MAX_ELAPSED: float = 120.0
const BOSS_2_STAR_MAX_ELAPSED: float = 170.0

const BOSS_OPPONENT_ID: String = "the_first_fallen"
const BOSS_STAGE_ID: String = "throne_room"

const COIN_STAR_OFFERS: Array[Dictionary] = [
	{
		"id": "coin_star_1",
		"stars": 1,
		"coin_cost": 150,
		"title_en": "+1 STAR",
		"title_id": "+1 BINTANG"
	},
	{
		"id": "coin_star_3",
		"stars": 3,
		"coin_cost": 400,
		"title_en": "+3 STARS",
		"title_id": "+3 BINTANG",
		"badge": "SAVE 50"
	}
]

const IAP_STAR_PACKAGES: Array[Dictionary] = [
	{
		"id": "iap_starter",
		"stars": 3,
		"price_idr": "Rp 9.000",
		"title_en": "Starter Star Pack",
		"title_id": "Paket Bintang Pemula",
		"badge": ""
	},
	{
		"id": "iap_valor",
		"stars": 6,
		"price_idr": "Rp 15.000",
		"title_en": "Valor Star Pack",
		"title_id": "Paket Bintang Valor",
		"badge": "POPULAR"
	},
	{
		"id": "iap_champion",
		"stars": 12,
		"price_idr": "Rp 25.000",
		"title_en": "Champion Star Pack",
		"title_id": "Paket Bintang Juara",
		"badge": "BEST VALUE"
	},
	{
		"id": "iap_sovereign",
		"stars": 126,
		"price_idr": "Rp 79.000",
		"title_en": "Sovereign All-Stories Pass",
		"title_id": "Sovereign Pass (Semua Cerita)",
		"badge": "ALL STORIES"
	}
]

static func _normalize_hero_id(hero_id: String) -> String:
	var key := hero_id.strip_edges().to_lower()
	return key if STORY_HERO_ORDER.has(key) else "aron"

## Returns the deterministic 8-round story journey for a playable hero.
## Rounds 1..7: the 7 other playable heroes on 7 distinct non-boss stages.
## Round 8: The First Fallen in Obsidian Throne Room.
static func get_hero_rounds(hero_id: String) -> Array[Dictionary]:
	var key := _normalize_hero_id(hero_id)
	var hero_idx := STORY_HERO_ORDER.find(key)
	var hero_count := STORY_HERO_ORDER.size()
	var stage_count := NON_BOSS_STAGES.size()

	var rounds: Array[Dictionary] = []
	for i in range(1, ROUNDS_PER_HERO):
		var opp_id: String = STORY_HERO_ORDER[(hero_idx + i) % hero_count]
		var stage_id: String = NON_BOSS_STAGES[(hero_idx + i - 1) % stage_count]
		rounds.append({
			"round_index": i,
			"opponent_id": opp_id,
			"stage_id": stage_id,
			"is_boss": false
		})

	rounds.append({
		"round_index": ROUNDS_PER_HERO,
		"opponent_id": BOSS_OPPONENT_ID,
		"stage_id": BOSS_STAGE_ID,
		"is_boss": true
	})
	return rounds

static func get_hero_round(hero_id: String, round_idx: int) -> Dictionary:
	var rounds := get_hero_rounds(hero_id)
	var clamped := clampi(round_idx, 1, ROUNDS_PER_HERO)
	return rounds[clamped - 1]

static func evaluate_round_stars(
	round_idx: int,
	time_remaining: float,
	elapsed_active_sec: float,
	is_sudden_death: bool = false
) -> int:
	if round_idx >= ROUNDS_PER_HERO:
		if elapsed_active_sec <= BOSS_3_STAR_MAX_ELAPSED:
			return 3
		elif elapsed_active_sec <= BOSS_2_STAR_MAX_ELAPSED:
			return 2
		return 1

	if is_sudden_death:
		return 1
	if time_remaining >= NORMAL_3_STAR_MIN_REMAINING:
		return 3
	if time_remaining >= NORMAL_2_STAR_MIN_REMAINING:
		return 2
	return 1

static func compute_coin_reward(won: bool, stars: int, is_first_clear: bool, is_boss: bool) -> int:
	if not won:
		return 15
	var clamped_stars := clampi(stars, 1, MAX_STARS_PER_ROUND)
	var base := 50
	if clamped_stars == 3:
		base = 120
	elif clamped_stars == 2:
		base = 80
	var bonus := (50 if is_first_clear else 0) + (80 if is_boss else 0)
	return base + bonus

static func get_hero_unlock_requirement(hero_id: String) -> int:
	var key := hero_id.strip_edges().to_lower()
	return int(HERO_STAR_REQUIREMENTS.get(key, 0))

static func get_coin_offer(offer_id: String) -> Dictionary:
	for offer in COIN_STAR_OFFERS:
		if str(offer.get("id", "")) == offer_id:
			return offer
	return {}

static func get_iap_package(pack_id: String) -> Dictionary:
	for pack in IAP_STAR_PACKAGES:
		if str(pack.get("id", "")) == pack_id:
			return pack
	return {}
