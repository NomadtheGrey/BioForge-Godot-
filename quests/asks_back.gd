class_name BioForgeAsksBack
extends RefCounted
## THE WORLD ASKS BACK — dynamic sagas (web
## src/game/quests/asksBackState.ts + asksBack/*.ts,
## Adam 2026-10-16), ported as one office because the
## Godot quest core is one office too; the web split
## (state/catalog/templates/generator/director/latch/
## echoes/zoneState/applyConsequences) survives here
## as named sections, not as eight files.
##
## THE LAWS, web-verbatim in spirit:
## - No AI generation: every title/text is an authored
##   fragment below with {slots} filled from the real
##   zone census (generate_zone), never invented prose.
## - Sagas only (Adam ruled against one-task quests):
##   2-6 steps on Anchor -> Need -> [Investigation] ->
##   [Complication] -> [Choice] -> Resolution -> [Echo].
## - The writer registry: a beat is only dealt when its
##   signal has a writer in main (WRITTEN_SIGNALS).
##   takeArtifact/markMemorial stay pending, as web.
## - Baseline contract: a step latches on what happened
##   DURING the step. First evaluation snapshots the
##   counters; at most one advance per saga per call.
## - Consequences feed generation: abundance shifts,
##   removals (the player's own are spared), settled
##   named individuals. Unmodified zones are untouched.
## - One optional save key (`asksBack`); the save format
##   stays version 1 forever, old saves read as empty.
## - Game days are wall-clock ten-minute days since the
##   record's first event (web asksGameDay), so offers
##   and cooldowns pace across sessions, not frames.
##
## Arc row: id|min_tier|eligible|anchor|weights|
##   cooldown|flags|titles(~)|text
## Beat row: beat|target|signal|detail|title|text
##   detail pairs are ; separated; count=a-b rolls,
##   species/flora=anchor|target, item=harvest:target.

const GAME_DAY_MS := 600000
const MAX_ACTIVE_SAGAS := 3
const OFFER_COOLDOWN_DAYS := 15
const ANCHOR_COOLDOWN_DAYS := 10
const PRECURSOR_SHARE_CAP := 0.1
const PERSONAL_ECHO_CAP := 0.35 # web: playtest, not gospel
const NEGLECT_DAYS := 2
const MAX_OFFERS_KEPT := 40
const MAX_ECHOES_KEPT := 60
const COOLDOWN_PRUNE_DAYS := 30

const WRITTEN_SIGNALS: Array[String] = [
	"witnessFauna", "witnessFlora", "tameFauna",
	"feedFauna", "cullFauna", "sampleFauna",
	"harvestFlora", "plantFlora", "buildStructure",
	"surveyPoints", "weatherWitness", "revisitZone",
	"chooseBranch", "resolveBranch", "echoResolve",
]
const PENDING_SIGNALS: Array[String] = [
	"takeArtifact", "markMemorial",
]
const OPTIONAL_BEATS: Array[String] = [
	"investigation", "complication", "choice", "echo",
]
const BEAT_ORDER: Array[String] = [
	"anchor", "need", "investigation", "complication",
	"choice", "resolution", "echo",
]
# Round-3 abstract-anchor ban (web ABSTRACT_OVERRIDE):
# beats whose only slot was the zone name re-anchor to
# concrete census content.
const ABSTRACT_OVERRIDE := {
	"saga_lost_one:complication": "anchor",
	"saga_border_grows:anchor": "anchor",
	"saga_border_grows:investigation": "anchor",
	"saga_far_country:anchor": "anchor",
	"saga_far_country:need": "anchor",
	"saga_far_country:investigation": "anchor",
	"saga_ruin_remembers:anchor": "ruin",
	"saga_ruin_remembers:need": "ruin",
	"saga_ruin_remembers:investigation": "ruin",
	"saga_ruin_remembers:echo": "ruin",
	"saga_ruin_remembers:resolution": "ruin",
	"saga_home_hunger:resolution": "home",
	"saga_echo_return:anchor": "anchor",
}
const WHERE_PHRASES: Array[String] = [
	"by the old stones", "where the light pools",
	"past the fern ring", "in the lee of the ridge",
	"where the ground changes color", "downwind of the old growth",
	"at the meadow's edge", "in the quiet part",
	"past the stones", "on the high ground",
]
const REWARD_POOLS: Array = [
	["soft_fiber", "dew_essence", "basic_compost"],
	["resin_sap", "sweet_nectar", "glow_spore"],
	["resin_sap", "sweet_nectar", "glow_spore"],
	["sweet_nectar", "glow_spore"],
]
const SETTLED_NAMES: Array[String] = [
	"Thistle", "Bramble", "Cinder", "Moss", "Pebble",
	"Wren", "Sorrel", "Tansy", "Lichen", "Ash", "Reed",
	"Flint", "Juniper", "Clover", "Drift", "Ember",
	"Fern", "Gale", "Hollow", "Ivy", "Brook", "Dusk",
	"Alder", "Birch",
]
const ECHO_FRAGMENTS := {
	"neglected": [
		"You never answered {Zone}. Whatever waited there went on without you — or it did not. The not-knowing is yours now.",
		"The call from {Zone} expired unanswered. The world does not sulk; it simply files you under \"busy\" and moves on. Mostly.",
	],
	"deadAnchor": [
		"The {Species} in {Zone} is dead. The world does not keep that ledger — it keeps the absence, and the absence has a shape.",
		"Something ended in {Zone} before you finished with it: the {Species}. Permanent, the way the wild means it. What you do with the ending is the quest now.",
	],
	"released_settled": [
		"The {Species} you released in {Zone} has settled — {where}, if the signs read true. It is wilder now, and it is alive. That was the whole of the bargain.",
		"Word travels the way animals travel: the {Species} you let go in {Zone} is still there, still free. You did one true thing, and the zone kept the receipt.",
	],
	"answered": [
		"You answered {Zone}. The ledger is balanced — for now. But ledgers reopen.",
	],
	"other": [
		"Something in {Zone} is unresolved. The world remembers; it will ask again.",
	],
}
const ECHO_ARC := {
	"neglected": "saga_echo_return",
	"deadAnchor": "saga_echo_return",
	"released_settled": "saga_lost_one",
	"answered": "saga_lost_one",
	"other": "saga_echo_return",
}
# Echo overlays (web echoes.ts): echo-return beats wear
# echo-aware authored prose; goals/targets never change.
const ECHO_OVERLAYS := {
	"neglected": {
		"title": "The Unanswered~An Unkept Appointment",
		"text": "You let {Zone} go unanswered once. The world filed it under \"busy\" — and now it is asking again. Go back. See what the days did with the waiting.",
		"anchor": "Walk It Back|The way back is the quest now — {Zone}, on foot, like it matters. Whatever waited is still waiting, or it is not. Either answer is an answer.",
		"resolution": "Answer It This Time|Do what the unanswered call asked. Feed it, mark it, carry it, or let it go — but do it on purpose, now, in {Zone}. Unanswered twice is a habit.",
	},
	"deadAnchor": {
		"title": "What the {Species} Left~The Absence",
		"text": "The {species} in {Zone} is dead — you left a quest half-done and the wild finished it its own way. Go back. The absence has a shape; learn it.",
		"anchor": "The Last Visit|Return to {Zone}. Not to finish — to witness what finished without you. Walk it slowly; the dead do not hurry, and neither should you.",
		"resolution": "Mark It|There is no fixing a death, only marking it. Stand where the {species} stood in {Zone} and let the ledger close. Then come back in a few days and see what the zone kept.",
	},
	"other": {
		"title": "Something Unresolved~The Open Ledger",
		"text": "Something in {Zone} never settled. The world remembers what you left open — go and close it, or look it in the eye and name why you will not.",
		"anchor": "Back Again|Return to {Zone}. The way back is part of the quest — walk it like it matters, because the world is keeping score on this one.",
		"resolution": "Close It|Do the thing the open ledger asks. Feed it, mark it, carry it, or let it go — but do it on purpose, and do it now, in {Zone}.",
	},
}

const ARC_ROWS: Array[String] = [
	"saga_lost_one|0|always|fauna:any|3,5,2|lost:anchor||The Lost One~{Species}, Alone|Something in {Zone} has lost its way: a {species}, separated and circling. Follow the thread. See where it leads.",
	"saga_border_grows|1|hybrid|fauna:any|2,5,3|margin:saga||Where {Family} Meets {Family2}~The Margin|{Zone} is margin country — {hybrid}, where {family} and {family2} argue into something new. Walk the argument. Learn its terms.",
	"saga_ruin_remembers|1|ruin|ruin|2,4,4|ruin:saga|precursor|What the Ruin Remembers~The Dead Place in {Zone}|The ruin in {Zone} has been quiet a long time, but quiet is not empty. Go carefully. Read what it left on the walls.",
	"saga_home_hunger|0|always|home|3,5,2|home:hunger||What Home Is Hungry For~The Hearth Asks|Home is an organism, and organisms get hungry. Yours wants something from {family} country — {Zone}, {hops} from the hearth.",
	"saga_bloom_watch|0|always|flora:harvestable|3,5,2|bloom:anchor||The Bloom Watch~{Flora}, In Season|The {flora} in {Zone} is coming into season. Plants keep appointments — be there for this one, and it will remember you.",
	"saga_pack_pressure|1|always|fauna:any|2,5,3|pressure:anchor||Teeth in {Zone}~The {Species} and the Hunter|Something is hunting in {Zone}, and the {species} know it. Pressure like this always ends in a decision — make it yours.",
	"saga_far_country|2|always|fauna:any|1,4,5|far:saga||The Wild Country~Beyond the {Family}|The map has an edge, and past it, weather you have never stood in. {Zone} is the doorway — the wild country is the room.",
	"saga_echo_return|0|always|none|5,4,1|echo:return|echoOnly|What {Zone} Kept~The Unanswered|{Zone} is owed a visit. Something there did not end the way it was left — go and see what the days did.",
]

const BEAT_ROWS := {
	"saga_lost_one": [
		"anchor|anchor|surveyPoints|count=2|Signs of the {Species}|Tracks {where} in {Zone}. Fresh. Something with four soft feet and no herd.",
		"need|anchor|witnessFauna|species=anchor|Find It|It is close now — a {species}, alone {where}. Witness it. Let it see you seeing it.",
		"complication|none|weatherWitness|mode=weather|{Weather} Coming|The sky over {Zone} is turning. {Weather} will scatter every trail — be out in it before the signs wash away.",
		"resolution|anchor|tameFauna|species=anchor|Bring It In|It is tired, and it has decided you are not a threat. Feed it, gentle it home — tame the {species}, or walk it to your hearth either way.",
		"echo|anchor|revisitZone|zx=zone;zz=zone;afterDays=3|After|Come back to {Zone} in a few days. See whether the {species} stayed, or whether the wild took it back — either answer is an answer.",
	],
	"saga_border_grows": [
		"anchor|none|known:zoneHybrid||Stand in the Margin|You are standing where two countries meet. The ground itself can't decide. Cross into the margin and let it read you.",
		"need|flora:harvestable|harvestFlora|flora=target;count=2-4|Taste Both Parents|Every margin has parents. Harvest the {flora} — it belongs to one side of the argument. Hold it up against the middle.",
		"investigation|none|surveyPoints|count=2-3|Map the Seam|Walk the seam and mark {count} points where the margin is strongest — where neither parent country reaches.",
		"resolution|flora:seedable|plantFlora|flora=target;count=2-3|Plant the Middle|The margin taught you its grammar. Sow {flora} in the middle ground — not to claim it, to join the argument. The {species} of the margin will inspect your work. Let them.",
		"echo|anchor|revisitZone|zx=zone;zz=zone;afterDays=4|What the Margin Kept|Return to {Zone} after some days. Margins remember gardeners — see what the middle kept of your planting, and whether the {species} approved.",
	],
	"saga_ruin_remembers": [
		"anchor|none|known:ruinEnter||Step Inside|The door is open and has been open for centuries. Cross the threshold of the ruin in {Zone}.",
		"need|none|known:glyphRuins|count=2-3|The Walls Talk|Glyphs, {where} — half-erased, deliberate. Read {count} of them before the light goes.",
		"investigation|none|surveyPoints|count=2-3|The Deep Rooms|The story's heart is never near the door. Map {count} points in the deep rooms — where the ruin stops pretending to be empty.",
		"complication|fauna:hunter|cullFauna|species=target;count=1-2|Something Lives Here Now|The ruin has a tenant: a {species}. It was here first. Drive it off or put it down — {count}, no more.",
		"resolution|none|known:heart||The Heart Room|Every dead place has one room it was built around. Find the heart room. Stand in it. Let it finish its sentence.",
		"echo|none|revisitZone|zx=zone;zz=zone;afterDays=2|After the Reading|Come back when you have slept on it. Ruins reread differently — the second visit is part of the quest, not an afterthought.",
	],
	"saga_home_hunger": [
		"anchor|flora:harvestable|known:itemCount|item=harvest:target;count=3-5|The First Craving|It started with a smell on the wind: {flora}. Bring {count} of it home from {Zone}.",
		"need|flora:harvestable|known:itemCount|item=harvest:target;count=3-5|The Second Craving|One hunger answered, another named: {flora} this time, {count} of it. Home is specific about what it wants.",
		"resolution|none|buildStructure|structure=ANY_GROWN|Feed the House|Grow something at home with what you brought — a wall, a floor, a room that wasn't there. Home eats building the way you eat bread.",
		"echo|home|revisitZone|zx=home;zz=home;afterDays=3|How the House Digests|Sleep a few days, then look at what you grew. Living architecture settles — see what yours settled into.",
	],
	"saga_bloom_watch": [
		"anchor|anchor|witnessFlora|flora=anchor|First Buds|The {flora} {where} is budding. Mark it. Watch it. This is the beginning of the appointment.",
		"need|anchor|harvestFlora|flora=anchor;count=3-5|The Hour|It is open now — {flora}, {count} harvests, at the hour it keeps. Crops do not wait, and neither does this quest.",
		"complication|fauna:any|cullFauna|species=target;count=1|Rivals at the Bloom|You are not the only one who noticed. A {species} wants the {flora} too — drive it off, or share. The bloom will judge.",
		"resolution|anchor|plantFlora|flora=anchor;count=2-4|Leave More Than You Took|The BioForge has the seeds. Sow {flora} back into {Zone} — {count} plantings — so next season is bigger than this one.",
		"echo|anchor|revisitZone|zx=zone;zz=zone;afterDays=5|Next Season|Come back when the cycle turns. If your planting took, {Zone} will show it — and the quest will know.",
	],
	"saga_pack_pressure": [
		"anchor|anchor|witnessFauna|species=anchor|The Nervous Herd|The {species} {where} are skittish, bunched, watching the treeline. Witness them — learn what fear looks like before you act on it.",
		"investigation|fauna:hunter|witnessFauna|species=target|Find the Teeth|There: a {species2}, {where2}. It is not evil — it is hungry. But hunger has a face now, and a name.",
		"choice|fauna:hunter|chooseBranch|options=cull:target,protect:anchor|Choose|Two ways, both honest. Cull the hunter and the herd breathes easy — or protect the herd another way: feed them, move with them, stand between. Choose, and live with the {Zone} that results.",
		"resolution|anchor|resolveBranch|anchor=anchor|What You Chose|Do what you decided — put down the hunter, or stand with the herd until the pressure passes. {Zone} will keep the score either way.",
		"echo|anchor|revisitZone|zx=zone;zz=zone;afterDays=4|The New Balance|Return in a few days and read the new balance of {Zone}. Predators and prey renegotiate constantly — see what your vote bought.",
	],
	"saga_far_country": [
		"anchor|none|surveyPoints|count=1|The Doorway|Stand in {Zone} and look outward. Mark the doorway — one survey point where {family} country ends and the wild country begins.",
		"need|none|known:zoneTier3||Stranger Ground|Find the tier-3 country — charged, living, or worse. Stand in it. Let it touch you and live to describe it.",
		"investigation|none|surveyPoints|count=2-4|Read It|Map {count} points in the wild country. The weird has geography too — learn its streets.",
		"resolution|anchor|witnessFauna|species=anchor|What Lives Out There|Everything lives somewhere. Find the {species} of the wild country — witness it, and bring the sight home like a lantern.",
		"echo|anchor|revisitZone|zx=home;zz=home;afterDays=2|The Map, Redrawn|Come home. Look at your map with wild-country eyes. The quest ends when the wild country stops feeling wild.",
	],
	"saga_echo_return": [
		"anchor|anchor|surveyPoints|count=1|Go Back|Return to {Zone}. The way back is part of the quest — walk it like it matters, because it does.",
		"need|anchor|echoNeed||Read What Changed|Look long at what is here now. Whatever ended here left a shape — learn the shape before you touch anything.",
		"resolution|anchor|echoResolve||Answer It|Do the thing the echo asks. Feed it, mark it, carry it, or let it go — but do it on purpose, and do it now.",
		"echo|anchor|revisitZone|zx=zone;zz=zone;afterDays=3|The Ledger|Come back in a few days and check the ledger. Answered echoes stay answered — unanswered ones find you again.",
	],
}

# Event kind -> [counter map, key field]. Data, not a
# switch: the ledger asks "how many", never "which".
const EVENT_COUNTERS := {
	"witness": ["witnessed", "species"],
	"tame": ["tamed", "species"],
	"feed": ["fed", "species"],
	"cull": ["culled", "species"],
	"sample": ["sampled", "species"],
	"harvest": ["harvestedFlora", "flora"],
	"plant": ["plantedFlora", "flora"],
	"build": ["builtStructures", "itemId"],
}
const COUNTER_FOR_SIGNAL := {
	"witnessFauna": "witnessed", "witnessFlora": "witnessed",
	"tameFauna": "tamed", "feedFauna": "fed",
	"cullFauna": "culled", "sampleFauna": "sampled",
	"harvestFlora": "harvestedFlora",
	"plantFlora": "plantedFlora",
}

var state: Dictionary = {}
static var _facts_cache: Dictionary = {}
static var _facts_seed: String = ""


func _init() -> void:
	state = empty_state()


static func empty_state() -> Dictionary:
	return {
		"version": 1, "owner": "local", "dayZero": 0,
		"events": {
			"witnessed": {}, "tamed": {}, "fed": {},
			"culled": {}, "sampled": {},
			"harvestedFlora": {}, "plantedFlora": {},
			"builtStructures": {}, "zoneVisits": {},
			"surveyedSpaces": {}, "weatherWitnessed": {},
			"choices": {}, "resolutions": {},
			"lastCullDay": {},
		},
		"memory": {"bonded": {}, "released": {},
			"builtZones": {}},
		"offers": [], "active": [], "completed": [],
		"echoes": [], "zoneState": {}, "cooldowns": [],
		"tracked": "",
	}


## Adopt a saved record (optional field; absent/corrupt
## reads as empty, never a crash — save law).
func from_dict(record: Dictionary) -> void:
	state = empty_state()
	if record.is_empty():
		return
	for key: String in state.keys():
		if record.has(key):
			state[key] = record[key]
	# Older records may lack the S2/S3 maps; grow them.
	var events: Dictionary = state["events"]
	for map_name: String in empty_state()["events"].keys():
		if not events.has(map_name):
			events[map_name] = {}


func to_dict() -> Dictionary:
	return state.duplicate(true)


func game_day(now_ms: int = -1) -> int:
	var zero := int(state.get("dayZero", 0))
	if zero <= 0:
		return 0
	var now := now_ms
	if now < 0:
		now = int(Time.get_unix_time_from_system() * 1000.0)
	return maxi(0, int((now - zero) / GAME_DAY_MS))


func _ensure_day_zero(now_ms: int) -> int:
	if int(state.get("dayZero", 0)) <= 0:
		state["dayZero"] = now_ms
	return game_day(now_ms)


## One ledger write (web applyAsksEvents). Fields:
## species/flora/zoneKey/spaceKey/weatherMode/itemId/count.
func record_event(kind: String, fields: Dictionary,
		now_ms: int = -1) -> void:
	var now := now_ms
	if now < 0:
		now = int(Time.get_unix_time_from_system() * 1000.0)
	var day := _ensure_day_zero(now)
	var events: Dictionary = state["events"]
	var count := int(fields.get("count", 1))
	if EVENT_COUNTERS.has(kind):
		var spec: Array = EVENT_COUNTERS[kind]
		var key := String(fields.get(String(spec[1]), ""))
		if key.is_empty():
			key = String(fields.get("flora", ""))
		if not key.is_empty():
			var map: Dictionary = events[String(spec[0])]
			map[key] = int(map.get(key, 0)) + count
		if kind == "cull" and not key.is_empty():
			events["lastCullDay"][key] = day
		return
	if kind == "zoneVisit":
		var zk := String(fields.get("zoneKey", ""))
		if zk.is_empty():
			return
		var visits: Dictionary = events["zoneVisits"]
		var prev: Dictionary = visits.get(zk, {})
		visits[zk] = {
			"visits": int(prev.get("visits", 0)) + 1,
			"firstDay": int(prev.get("firstDay", day)),
			"lastDay": day,
		}
		return
	if kind == "survey":
		var sk := String(fields.get("spaceKey", ""))
		if not sk.is_empty() \
				and not events["surveyedSpaces"].has(sk):
			events["surveyedSpaces"][sk] = day
		return
	if kind == "weather":
		var zk2 := String(fields.get("zoneKey", ""))
		var mode := String(fields.get("weatherMode", ""))
		if not zk2.is_empty() and not mode.is_empty():
			events["weatherWitnessed"][zk2] = {
				"mode": mode, "day": day}


## A branch choice latches once, ever (web
## recordAsksChoice): a recorded choice never rewrites.
func record_choice(saga_id: String, option: String,
		now_ms: int = -1) -> bool:
	var choices: Dictionary = state["events"]["choices"]
	if choices.has(saga_id):
		return false
	if now_ms >= 0:
		_ensure_day_zero(now_ms)
	choices[saga_id] = option
	return true


# ------------------------------------------------------------------
# Catalog: real zone facts from the real dealing.
# ------------------------------------------------------------------

static func zone_facts(world_seed: String,
		coords: Vector2i) -> Dictionary:
	if _facts_seed != world_seed:
		_facts_cache.clear()
		_facts_seed = world_seed
	var key := str(coords.x) + "," + str(coords.y)
	if _facts_cache.has(key):
		return _facts_cache[key]
	var info := BioForgeWorldGen.zone_info(world_seed, coords)
	var dealt := BioForgeWorldGen.generate_zone(world_seed, coords)
	var census_fauna: Array[String] = []
	for entity: Dictionary in dealt["fauna"]:
		var sp := String(entity["species"])
		if sp not in census_fauna:
			census_fauna.append(sp)
	var census_flora: Array[String] = []
	for entity: Dictionary in dealt["flora"]:
		var sp2 := String(entity["species"])
		if sp2 not in census_flora:
			census_flora.append(sp2)
	var has_ruin := false
	for structure: Dictionary in dealt.get("structures", []):
		if String(structure["type"]) == "ruin_landmark":
			has_ruin = true
	var hybrid: Dictionary = info.get("hybrid", {})
	var families: Array[String] = [String(info["family"])]
	if not hybrid.is_empty():
		families.append(String(hybrid["secondary"]))
	var facts := {
		"zx": coords.x, "zz": coords.y,
		"family": String(info["family"]),
		"families": families,
		"name": String(info["name"]),
		"hops": int(info["hops"]),
		"hybrid": hybrid,
		"weather": String(info["weather"]),
		"censusFauna": census_fauna,
		"censusFlora": census_flora,
		"hasRuin": has_ruin,
	}
	_facts_cache[key] = facts
	return facts


static func fauna_name(id: String) -> String:
	var def := BioForgeSpeciesData.fauna_def(id)
	return String(def.get("name", id.to_lower()))


static func flora_name(id: String) -> String:
	var def := BioForgeSpeciesData.flora_def(id)
	return String(def.get("name", id.to_lower()))


static func _cap(text: String) -> String:
	if text.is_empty():
		return text
	return text.substr(0, 1).to_upper() + text.substr(1)


static func _fill(template: String, slots: Dictionary) -> String:
	var out := template
	for key: String in slots.keys():
		out = out.replace("{" + key + "}", str(slots[key]))
	return out


static func _slots_filled(text: String) -> bool:
	return not text.contains("{") and not text.contains("}")


static func _dice(seed_text: String) -> BioForgeWorldGen.WebRng:
	return BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(seed_text))


static func _weighted(rng: BioForgeWorldGen.WebRng,
		entries: Array) -> Variant:
	var total := 0.0
	for entry: Array in entries:
		total += float(entry[1])
	var roll := rng.next_float() * total
	for entry: Array in entries:
		roll -= float(entry[1])
		if roll <= 0.0:
			return entry[0]
	return entries[entries.size() - 1][0]


# ------------------------------------------------------------------
# Generator: deterministic saga from census + authored rows.
# ------------------------------------------------------------------

static func arc_defs() -> Array:
	var out: Array = []
	for row: String in ARC_ROWS:
		var p := row.split("|")
		out.append({
			"id": p[0], "min_tier": int(p[1]),
			"eligible": p[2], "anchor": p[3],
			"weights": p[4].split(","),
			"cooldown": p[5], "flags": p[6],
			"titles": p[7].split("~"), "text": p[8],
		})
	return out


func _pick_target(zone: Dictionary, sel: String,
		rng: BioForgeWorldGen.WebRng, exclude_id: String,
		removed: Array, abundance: Dictionary) -> Dictionary:
	if sel == "none":
		return {"domain": "none", "id": "none", "name": ""}
	if sel == "ruin":
		return {"domain": "ruin", "id": "ruin",
			"name": "the ruin"}
	if sel == "home":
		return {"domain": "home", "id": "home",
			"name": "home"}
	var bits := sel.split(":")
	var domain := bits[0]
	var filter := bits[1] if bits.size() > 1 else "any"
	var pool: Array = []
	var census: Array = zone["censusFauna"] \
		if domain == "fauna" else zone["censusFlora"]
	for id: String in census:
		if id in removed:
			continue
		if filter == "hunter" and BioForgeSpeciesData \
				.hunt_kind(id).is_empty():
			continue
		if filter == "harvestable" and BioForgeHarvest \
				.def_of(id).is_empty():
			continue
		if filter == "seedable" and not BioForgeHarvest \
				.propagates_by_seed(id):
			continue
		pool.append(id)
	if not exclude_id.is_empty() and pool.size() > 1:
		pool.erase(exclude_id)
	if pool.is_empty():
		return {}
	var entries: Array = []
	for id: String in pool:
		entries.append([id, maxf(0.0,
			float(abundance.get(id, 1.0)))])
	var picked := String(_weighted(rng, entries))
	var display := fauna_name(picked).to_lower() \
		if domain == "fauna" else flora_name(picked).to_lower()
	return {"domain": domain, "id": picked, "name": display}


func _base_slots(zone: Dictionary,
		rng: BioForgeWorldGen.WebRng) -> Dictionary:
	var families: Array = zone["families"]
	var fam1 := String(BioForgeBiomeData.family(
		String(families[0])).get("name", families[0]))
	var fam2 := fam1
	if families.size() > 1:
		fam2 = String(BioForgeBiomeData.family(
			String(families[1])).get("name", families[1]))
	var hybrid: Dictionary = zone["hybrid"]
	var hybrid_name := fam1.to_lower()
	if not hybrid.is_empty():
		hybrid_name = String(hybrid["def"]["name"])
	var weather := String(zone["weather"])
	var hops := int(zone["hops"])
	return {
		"Zone": String(zone["name"]),
		"zone": String(zone["name"]).to_lower(),
		"family": fam1.to_lower(), "family2": fam2.to_lower(),
		"Family": fam1, "Family2": fam2,
		"hybrid": hybrid_name,
		"weather": weather, "Weather": _cap(weather),
		"hops": "1 zone" if hops == 1 else str(hops) + " zones",
		"where": WHERE_PHRASES[rng.pick_index(
			WHERE_PHRASES.size())],
		"where2": WHERE_PHRASES[rng.pick_index(
			WHERE_PHRASES.size())],
	}


func _target_slots(base: Dictionary, anchor: Dictionary,
		target: Dictionary) -> Dictionary:
	var slots := base.duplicate()
	var fauna_anchor := anchor if String(anchor.get(
		"domain", "")) == "fauna" else {}
	var flora_anchor := anchor if String(anchor.get(
		"domain", "")) == "flora" else {}
	var fauna_target := target if String(target.get(
		"domain", "")) == "fauna" else {}
	var flora_target := target if String(target.get(
		"domain", "")) == "flora" else {}
	var sp: Dictionary = fauna_anchor \
		if not fauna_anchor.is_empty() else fauna_target
	if not sp.is_empty():
		slots["Species"] = _cap(String(sp["name"]))
		slots["species"] = String(sp["name"])
	var fl: Dictionary = flora_anchor \
		if not flora_anchor.is_empty() else flora_target
	if not fl.is_empty():
		slots["Flora"] = _cap(String(fl["name"]))
		slots["flora"] = String(fl["name"])
	if not fauna_target.is_empty():
		slots["Species2"] = _cap(String(fauna_target["name"]))
		slots["species2"] = String(fauna_target["name"])
	if not flora_target.is_empty():
		slots["Flora2"] = _cap(String(flora_target["name"]))
		slots["flora2"] = String(flora_target["name"])
	return slots


## Detail template -> goal dict. Returns {} when the
## beat cannot be written (no harvest item, bad anchor).
func _goal_for(signal_name: String, detail_text: String,
		anchor: Dictionary, target: Dictionary,
		zone: Dictionary,
		rng: BioForgeWorldGen.WebRng) -> Dictionary:
	# echo_return's need reads the anchor's domain (web).
	if signal_name == "echoNeed":
		if String(target.get("domain", "")) == "fauna":
			return {"kind": "PROPOSED",
				"signal_name": "witnessFauna",
				"detail": {"species": String(target["id"])}}
		return {"kind": "PROPOSED",
			"signal_name": "surveyPoints",
			"detail": {"count": 2}}
	var detail: Dictionary = {}
	if not detail_text.is_empty():
		for pair: String in detail_text.split(";"):
			var kv := pair.split("=")
			var key := kv[0]
			var value := kv[1] if kv.size() > 1 else ""
			if key == "count" and value.contains("-"):
				var bounds := value.split("-")
				detail[key] = rng.int_range(
					int(bounds[0]), int(bounds[1]))
				continue
			if key == "count" or key == "afterDays":
				detail[key] = int(value)
				continue
			if value == "anchor":
				detail[key] = String(anchor.get("id", ""))
				continue
			if value == "target":
				detail[key] = String(target.get("id", ""))
				continue
			if value == "weather":
				detail[key] = String(zone["weather"])
				continue
			if value == "zone":
				detail[key] = int(zone["zx"]) \
					if key == "zx" else int(zone["zz"])
				continue
			if value == "home":
				detail[key] = 0
				continue
			if value == "harvest:target":
				var item := String(BioForgeHarvest.def_of(
					String(target.get("id", ""))).get(
					"item", ""))
				if item.is_empty():
					return {}
				detail["itemId"] = item
				continue
			if key == "options":
				var options: Array[String] = []
				for opt: String in value.split(","):
					var bits := opt.split(":")
					var who := String(anchor.get("id", ""))
					if bits[1] == "target":
						who = String(target.get("id", ""))
					options.append(bits[0] + ":" + who)
				detail[key] = options
				continue
			detail[key] = value
	if signal_name.begins_with("known:"):
		var goal := {"kind": signal_name.substr(6)}
		for key: String in detail.keys():
			goal[key] = detail[key]
		return {"kind": "KNOWN", "goal": goal}
	if signal_name not in WRITTEN_SIGNALS:
		return {}
	return {"kind": "PROPOSED", "signal_name": signal_name,
		"detail": detail}


func _try_saga(arc: Dictionary, world_seed: String,
		zone: Dictionary, day: int, profile_tier: int,
		rng: BioForgeWorldGen.WebRng,
		opts: Dictionary) -> Dictionary:
	if profile_tier < int(arc["min_tier"]):
		return {}
	var eligible := String(arc["eligible"])
	if eligible == "hybrid" and (zone["hybrid"] as Dictionary).is_empty():
		return {}
	if eligible == "ruin" and not bool(zone["hasRuin"]):
		return {}
	var removed: Array = opts.get("removed", [])
	var abundance: Dictionary = opts.get("abundance", {})
	var anchor: Dictionary = opts.get("echoAnchor", {})
	if anchor.is_empty():
		anchor = _pick_target(zone, String(arc["anchor"]),
			rng, "", removed, abundance)
		if anchor.is_empty():
			return {}
	var weights: Array = arc["weights"]
	var size_class := String(_weighted(rng, [
		["short", int(weights[0])],
		["standard", int(weights[1])],
		["epic", int(weights[2])]]))
	var force := String(opts.get("forceSize", ""))
	if force == "short":
		size_class = "short"
	if force == "long":
		size_class = "epic" if rng.chance(0.6) else "standard"
	var target_len := rng.int_range(2, 3) \
		if size_class == "short" else rng.int_range(3, 4) \
		if size_class == "standard" else rng.int_range(4, 6)
	var by_beat: Dictionary = {}
	for row: String in BEAT_ROWS[String(arc["id"])]:
		by_beat[row.split("|")[0]] = row
	var chosen: Array[String] = ["anchor", "resolution"]
	if target_len >= 3 and by_beat.has("need"):
		chosen.append("need")
	var optionals: Array = []
	for beat: String in OPTIONAL_BEATS:
		if by_beat.has(beat):
			optionals.append(beat)
	optionals = rng.shuffled(optionals)
	for beat: String in optionals:
		if chosen.size() >= target_len:
			break
		chosen.append(beat)
	# A resolution that needs a choice is not offered
	# without one (web generator invariant).
	if by_beat.has("choice") and "choice" not in chosen \
			and chosen.size() < 6:
		chosen.append("choice")
	chosen.sort_custom(func(a: String, b: String) -> bool:
		return BEAT_ORDER.find(a) < BEAT_ORDER.find(b))
	var steps: Array = []
	var base := _base_slots(zone, rng)
	var used_pairs: Array[String] = []
	var anchor_or_null := anchor
	if String(anchor["domain"]) in ["none", "ruin", "home"]:
		anchor_or_null = {}
	for beat: String in chosen:
		var parts: Array = String(by_beat[beat]).split("|")
		var placed := false
		for attempt in range(3):
			var d := rng
			if attempt > 0:
				d = _dice("dynq|" + world_seed + "|"
					+ str(zone["zx"]) + "|" + str(zone["zz"])
					+ "|" + str(day) + "|local|saga-beat-"
					+ beat + "-" + str(attempt))
			var sel := String(ABSTRACT_OVERRIDE.get(
				String(arc["id"]) + ":" + beat, parts[1]))
			var target := anchor
			if sel != "anchor":
				target = _pick_target(zone, sel, d,
					String(anchor["id"]), removed, abundance)
			if target.is_empty():
				break
			var goal := _goal_for(parts[2], parts[3],
				anchor_or_null if not anchor_or_null.is_empty()
					else anchor,
				target, zone, d)
			if goal.is_empty():
				break
			var pair_key := JSON.stringify(goal) + "|" \
				+ String(target["domain"]) + ":" \
				+ String(target["id"])
			if pair_key in used_pairs:
				continue
			used_pairs.append(pair_key)
			var slots := _target_slots(base,
				anchor_or_null, target)
			var detail: Dictionary = goal.get("detail",
				goal.get("goal", {}))
			if detail.has("count"):
				slots["count"] = int(detail["count"])
				slots["Count"] = int(detail["count"])
			var title := _fill(parts[4], slots)
			var text := _fill(parts[5], slots)
			if not _slots_filled(title) \
					or not _slots_filled(text) \
					or title.length() < 3 \
					or text.length() < 20:
				break
			steps.append({
				"n": steps.size() + 1, "beat": beat,
				"title": title, "text": text,
				"goal": goal,
				"target": target.duplicate(),
			})
			placed = true
			break
		if not placed and beat in ["anchor", "need",
				"resolution"]:
			return {}
	var concrete := false
	var signals: Array[String] = []
	for step: Dictionary in steps:
		if String(step["target"]["domain"]) in [
				"fauna", "flora", "ruin", "home", "zone"]:
			concrete = true
		if String(step["goal"]["kind"]) == "PROPOSED":
			signals.append(String(step["goal"]["signal_name"]))
	if not concrete:
		return {}
	if "resolveBranch" in signals \
			and "chooseBranch" not in signals:
		return {}
	var aslots := _target_slots(base, anchor, anchor)
	var title2 := _fill(String((arc["titles"] as Array)[
		rng.pick_index((arc["titles"] as Array).size())]),
		aslots)
	var text2 := _fill(String(arc["text"]), aslots)
	if not _slots_filled(title2) or not _slots_filled(text2):
		return {}
	var hops := int(zone["hops"])
	var tier := 0
	if hops >= 9:
		tier = 3
	elif hops >= 6:
		tier = 2
	elif hops >= 3:
		tier = 1
	if size_class == "epic":
		tier = mini(3, tier + 1)
	var pool: Array = REWARD_POOLS[mini(tier, 3)]
	var reward_ids: Array = rng.shuffled(pool).slice(
		0, mini(3, steps.size()))
	var reward_items: Array = []
	for item_id: String in reward_ids:
		reward_items.append({"itemId": item_id,
			"count": 2 + tier})
	var cooldown := String(arc["cooldown"])
	if cooldown.ends_with(":anchor"):
		cooldown = cooldown.trim_suffix("anchor") \
			+ String(anchor["id"])
	var id_hash := BioForgeWorldGen.hash_text(
		"dynq-id|" + world_seed + "|" + str(zone["zx"])
		+ "|" + str(zone["zz"]) + "|" + str(day)
		+ "|local|" + String(arc["id"]))
	return {
		"id": "q_dyn_" + "%08x" % id_hash,
		"arc": String(arc["id"]), "title": title2,
		"text": text2, "zx": int(zone["zx"]),
		"zz": int(zone["zz"]),
		"zoneKey": str(zone["zx"]) + "," + str(zone["zz"]),
		"zoneName": String(zone["name"]), "day": day,
		"steps": steps,
		"reward": {"tier": tier, "items": reward_items},
		"cooldownTags": [cooldown,
			"zone:" + str(zone["zx"]) + "," + str(zone["zz"])],
		"owner": "local",
	}


## Same (seed, zone, day, tier, salt) -> same saga.
func generate_saga(world_seed: String, coords: Vector2i,
		day: int, profile_tier: int,
		opts: Dictionary = {}) -> Dictionary:
	var zone := zone_facts(world_seed, coords)
	var rng := _dice("dynq|" + world_seed + "|"
		+ str(coords.x) + "|" + str(coords.y) + "|"
		+ str(day) + "|local|"
		+ String(opts.get("salt", "saga")))
	var order := rng.shuffled(arc_defs())
	for arc: Dictionary in order:
		var flags := String(arc["flags"])
		if flags.contains("echoOnly") \
				and String(opts.get("arcId", "")) \
					!= String(arc["id"]):
			continue
		if not String(opts.get("arcId", "")).is_empty() \
				and String(opts["arcId"]) != String(arc["id"]):
			continue
		if String(arc["id"]) in opts.get("excludeArcs", []):
			continue
		var saga := _try_saga(arc, world_seed, zone, day,
			profile_tier, rng, opts)
		if not saga.is_empty():
			return saga
	return {}


# ------------------------------------------------------------------
# Echoes + zone consequences (web echoes/zoneState).
# ------------------------------------------------------------------

func write_echo(world_seed: String, kind: String,
		coords: Vector2i, day: int, species: String = "",
		flora: String = "", suffix: String = "",
		individual: String = "") -> Dictionary:
	var zone := zone_facts(world_seed, coords)
	var rng := _dice("asks-echotext|" + world_seed + "|"
		+ kind + "|" + str(coords.x) + "|" + str(coords.y)
		+ "|" + str(day) + "|" + suffix)
	var frags: Array = ECHO_FRAGMENTS.get(kind,
		ECHO_FRAGMENTS["other"])
	var slots := {
		"Zone": String(zone["name"]),
		"zone": String(zone["name"]).to_lower(),
		"where": WHERE_PHRASES[rng.pick_index(
			WHERE_PHRASES.size())],
	}
	if not species.is_empty():
		slots["Species"] = _cap(fauna_name(species).to_lower())
		slots["species"] = fauna_name(species).to_lower()
	if not flora.is_empty():
		slots["Flora"] = _cap(flora_name(flora).to_lower())
		slots["flora"] = flora_name(flora).to_lower()
	var id_hash := BioForgeWorldGen.hash_text(
		"asks-echo|" + world_seed + "|" + kind + "|"
		+ str(coords.x) + "|" + str(coords.y) + "|"
		+ str(day) + "|" + suffix)
	return {
		"id": "echo_" + "%08x" % id_hash, "kind": kind,
		"zoneKey": str(coords.x) + "," + str(coords.y),
		"species": species, "flora": flora,
		"individual": individual, "day": day,
		"text": _fill(String(frags[rng.pick_index(
			frags.size())]), slots),
		"consumedBy": [],
	}


func zone_consequences(zone_key: String) -> Dictionary:
	var zc: Dictionary = state["zoneState"].get(zone_key, {})
	return {
		"abundance": zc.get("abundance", {}),
		"removed": zc.get("removed", []),
		"settled": zc.get("settled", []),
	}


func zone_changed(zone_key: String) -> bool:
	var zc := zone_consequences(zone_key)
	if not (zc["removed"] as Array).is_empty():
		return true
	if not (zc["settled"] as Array).is_empty():
		return true
	for mult: Variant in (zc["abundance"] as Dictionary).values():
		if float(mult) != 1.0:
			return true
	return false


func shift_abundance(zone_key: String, species: String,
		mult: float) -> void:
	var zc := zone_consequences(zone_key)
	var abundance: Dictionary = zc["abundance"]
	abundance[species] = float(abundance.get(species, 1.0)) * mult
	zc["abundance"] = abundance
	state["zoneState"][zone_key] = zc


func remove_species(zone_key: String, species: String) -> void:
	var zc := zone_consequences(zone_key)
	if species in zc["removed"]:
		return
	(zc["abundance"] as Dictionary).erase(species)
	(zc["removed"] as Array).append(species)
	state["zoneState"][zone_key] = zc


## A released creature settles by name (web S4): the
## record + a released_settled echo, so consequences
## come back as named anchors, not only prose.
func settle_released(world_seed: String, coords: Vector2i,
		species: String, day: int,
		given_name: String = "") -> Dictionary:
	var rng := _dice("asks-settle|" + world_seed + "|"
		+ str(coords.x) + "|" + str(coords.y) + "|"
		+ species + "|" + str(day))
	var name := given_name
	if name.is_empty():
		name = SETTLED_NAMES[rng.pick_index(
			SETTLED_NAMES.size())]
	var id_hash := BioForgeWorldGen.hash_text(world_seed
		+ "|" + str(coords.x) + "|" + str(coords.y) + "|"
		+ species + "|" + str(day) + "|" + name)
	var individual := {
		"id": "set_" + "%08x" % id_hash,
		"species": species, "name": name,
		"zoneKey": str(coords.x) + "," + str(coords.y),
		"day": day,
	}
	var zc := zone_consequences(individual["zoneKey"])
	var present := false
	for entry: Dictionary in zc["settled"]:
		if String(entry["id"]) == String(individual["id"]):
			present = true
	if not present:
		(zc["settled"] as Array).append(individual)
		state["zoneState"][individual["zoneKey"]] = zc
		(state["echoes"] as Array).append(write_echo(
			world_seed, "released_settled", coords, day,
			species, "", String(individual["id"]), name))
	var released: Dictionary = state["memory"]["released"]
	released[species] = int(released.get(species, 0)) + 1
	return individual


## Apply consequences to dealt/loaded lists (web
## applyConsequences). Pure: inputs never mutated;
## untouched zones return their lists unchanged, so
## base dealing is byte-identical. Removals spare the
## player's own (tamed / planted) in both modes;
## abundance scales only a fresh roll, never a
## lived-in zone (it would double-count the player).
func apply_consequences(fauna: Array, flora: Array,
		coords: Vector2i, mode: String) -> Dictionary:
	var key := str(coords.x) + "," + str(coords.y)
	if not zone_changed(key):
		return {"fauna": fauna, "flora": flora,
			"changed": false}
	var zc := zone_consequences(key)
	var removed: Array = zc["removed"]
	var out_fauna: Array = []
	for entity: Dictionary in fauna:
		if String(entity["species"]) in removed \
				and not bool(entity.get("is_tamed", false)):
			continue
		out_fauna.append(entity)
	var out_flora: Array = []
	for entity: Dictionary in flora:
		if String(entity["species"]) in removed \
				and not bool(entity.get(
					"is_player_planted", false)):
			continue
		out_flora.append(entity)
	if mode == "generate":
		out_fauna = _scale_census(out_fauna,
			zc["abundance"])
		out_flora = _scale_census(out_flora,
			zc["abundance"])
	for settled: Dictionary in zc["settled"]:
		var present := false
		for entity: Dictionary in out_fauna:
			if String(entity.get("id", "")) \
					== String(settled["id"]):
				present = true
			if String(entity["species"]) \
					== String(settled["species"]) \
					and String(entity.get("custom_name", "")) \
						== String(settled["name"]):
				present = true
		if not present:
			out_fauna.append(_materialize_settled(settled))
	return {"fauna": out_fauna, "flora": out_flora,
		"changed": true}


func _scale_census(list: Array,
		abundance: Dictionary) -> Array:
	var groups: Dictionary = {}
	for i in range(list.size()):
		var sp := String(list[i]["species"])
		if not groups.has(sp):
			groups[sp] = []
		(groups[sp] as Array).append(i)
	var kept: Array[int] = []
	var clones: Array = []
	for sp: String in groups.keys():
		var idxs: Array = groups[sp]
		var factor := float(abundance.get(sp, 1.0))
		if factor == 1.0:
			for i: int in idxs:
				kept.append(i)
			continue
		if factor < 1.0:
			# Thin, never extirpate: removals do that.
			var keep := maxi(1, int(ceil(
				float(idxs.size()) * factor)))
			for i: int in idxs.slice(0, keep):
				kept.append(i)
			continue
		for i: int in idxs:
			kept.append(i)
		var extra := int(floor(float(idxs.size())
			* (factor - 1.0)))
		for k in range(extra):
			var clone: Dictionary = list[idxs[k]].duplicate(true)
			clone["id"] = String(clone.get("id", sp)) \
				+ ":ab" + str(k)
			var pos: Vector2 = clone.get(
				"local_position", Vector2.ZERO)
			pos += Vector2(0.9 * float(k + 1),
				0.7 * float(k + 1))
			pos.x = clampf(pos.x, -70.0, 70.0)
			pos.y = clampf(pos.y, -70.0, 70.0)
			clone["local_position"] = pos
			if clone.has("target"):
				clone["target"] = pos
			clones.append(clone)
	var out: Array = []
	for i in range(list.size()):
		if i in kept:
			out.append(list[i])
	out.append_array(clones)
	return out


func _materialize_settled(settled: Dictionary) -> Dictionary:
	var rng := _dice("asks-settle-pos|"
		+ String(settled["id"]))
	var pos := Vector2((rng.next_float() * 2.0 - 1.0) * 55.0,
		(rng.next_float() * 2.0 - 1.0) * 55.0)
	var def := BioForgeSpeciesData.fauna_def(
		String(settled["species"]))
	return {
		"id": String(settled["id"]),
		"species": String(settled["species"]),
		"name": fauna_name(String(settled["species"])),
		"custom_name": String(settled["name"]),
		"local_position": pos, "target": pos,
		"rotation": rng.next_float() * TAU,
		"state": "wandering", "is_tamed": false,
		"speed": float(def.get("speed", 1.5)),
		"health": float(def.get("health", 30)),
		"max_health": float(def.get("health", 30)),
		"scale": 1.0, "def": def,
	}


# ------------------------------------------------------------------
# Director: which saga, when, about what. Deterministic
# rules on day roll / zone entry, never per frame.
# ------------------------------------------------------------------

func profile_tier() -> int:
	var max_hops := 0
	for key: String in state["events"]["zoneVisits"].keys():
		var bits := key.split(",")
		if bits.size() == 2:
			max_hops = maxi(max_hops,
				absi(int(bits[0])) + absi(int(bits[1])))
	return mini(3, int(max_hops / 3))


func _echo_for_zone(coords: Vector2i, day: int) -> Dictionary:
	var key := str(coords.x) + "," + str(coords.y)
	var best: Dictionary = {}
	for echo: Dictionary in state["echoes"]:
		if String(echo["zoneKey"]) != key:
			continue
		if int(echo["day"]) >= day:
			continue
		if not (echo["consumedBy"] as Array).is_empty():
			continue
		if String(echo["kind"]) == "answered" \
				and String(echo.get("species", "")).is_empty():
			continue
		if best.is_empty() or int(echo["day"]) < int(best["day"]):
			best = echo
	return best


func _apply_echo_overlay(offer: Dictionary,
		echo: Dictionary) -> Dictionary:
	var overlay: Dictionary = ECHO_OVERLAYS.get(
		String(echo["kind"]), {})
	if overlay.is_empty() \
			or String(offer["arc"]) != "saga_echo_return":
		return offer
	var slots := {"Zone": String(offer["zoneName"])}
	if not String(echo.get("species", "")).is_empty():
		slots["Species"] = _cap(fauna_name(
			String(echo["species"])).to_lower())
		slots["species"] = fauna_name(
			String(echo["species"])).to_lower()
	var out := offer.duplicate(true)
	var rng := _dice("asks-overlay|" + String(offer["id"])
		+ "|" + String(echo["id"]))
	var titles: Array = String(overlay["title"]).split("~")
	var title := _fill(String(titles[rng.pick_index(
		titles.size())]), slots)
	var text := _fill(String(overlay["text"]), slots)
	if _slots_filled(title) and _slots_filled(text):
		out["title"] = title
		out["text"] = text
	for step: Dictionary in out["steps"]:
		var beat := String(step["beat"])
		if not overlay.has(beat):
			continue
		var bits: Array = String(overlay[beat]).split("|")
		var beat_title := _fill(bits[0], slots)
		var beat_text := _fill(bits[1], slots)
		if _slots_filled(beat_title) \
				and _slots_filled(beat_text):
			step["title"] = beat_title
			step["text"] = beat_text
	return out


## Run once; returns true when the record changed.
func run_director(world_seed: String, coords: Vector2i,
		now_ms: int = -1) -> bool:
	var now := now_ms
	if now < 0:
		now = int(Time.get_unix_time_from_system() * 1000.0)
	var day := _ensure_day_zero(now)
	var changed := false
	# Housekeeping: ignored offers expire into neglect
	# echoes — not deleted, remembered.
	var kept: Array = []
	for offer: Dictionary in state["offers"]:
		if day - int(offer["day"]) >= NEGLECT_DAYS:
			(state["echoes"] as Array).append(write_echo(
				world_seed, "neglected",
				Vector2i(int(offer["zx"]), int(offer["zz"])),
				day, "", "", String(offer["id"])))
			changed = true
			continue
		kept.append(offer)
	state["offers"] = kept
	var offered_today := false
	for offer: Dictionary in kept:
		if int(offer["day"]) == day:
			offered_today = true
	if (state["active"] as Array).size() < MAX_ACTIVE_SAGAS \
			and not offered_today:
		var selected := _select_offer(world_seed, coords, day)
		if not selected.is_empty():
			var offer: Dictionary = selected["offer"]
			(state["offers"] as Array).append(offer)
			for tag: String in selected["tags"]:
				(state["cooldowns"] as Array).append(
					{"tag": tag, "day": day})
			var echo: Dictionary = selected.get("echo", {})
			if not echo.is_empty():
				for entry: Dictionary in state["echoes"]:
					if String(entry["id"]) == String(echo["id"]):
						(entry["consumedBy"] as Array).append(
							String(offer["id"]))
			changed = true
	if not changed:
		return false
	if (state["offers"] as Array).size() > MAX_OFFERS_KEPT:
		state["offers"] = (state["offers"] as Array).slice(
			-MAX_OFFERS_KEPT)
	if (state["echoes"] as Array).size() > MAX_ECHOES_KEPT:
		state["echoes"] = (state["echoes"] as Array).slice(
			-MAX_ECHOES_KEPT)
	var pruned: Array = []
	for entry: Dictionary in state["cooldowns"]:
		if day - int(entry["day"]) < COOLDOWN_PRUNE_DAYS:
			pruned.append(entry)
	state["cooldowns"] = pruned
	return true


func _select_offer(world_seed: String, coords: Vector2i,
		day: int) -> Dictionary:
	var zone := zone_facts(world_seed, coords)
	var tier := profile_tier()
	var zkey := str(coords.x) + "," + str(coords.y)
	var zc := zone_consequences(zkey)
	var offers: Array = state["offers"]
	var recent: Array = offers.slice(-20)
	var force_generic := false
	if recent.size() >= 10:
		var personal := 0
		for offer: Dictionary in recent:
			if offer.has("echoUsed") \
					or bool(offer.get("personalUsed", false)):
				personal += 1
		if float(personal) / float(recent.size()) \
				>= PERSONAL_ECHO_CAP:
			force_generic = true
	var exclude: Array[String] = []
	if not recent.is_empty():
		var precursor := 0
		for offer: Dictionary in recent:
			if String(offer["arc"]) == "saga_ruin_remembers":
				precursor += 1
		if float(precursor) / float(recent.size()) \
				>= PRECURSOR_SHARE_CAP:
			exclude.append("saga_ruin_remembers")
	# Length anti-clustering (web pacing): two of a
	# length class forbid a third.
	var want_len := ""
	if offers.size() >= 2:
		var a: Dictionary = offers[offers.size() - 2]
		var b: Dictionary = offers[offers.size() - 1]
		var short_a := (a["steps"] as Array).size() <= 3
		var short_b := (b["steps"] as Array).size() <= 3
		if short_a == short_b:
			want_len = "long" if short_a else "short"
	var base_opts := {
		"removed": zc["removed"],
		"abundance": zc["abundance"],
		"excludeArcs": exclude, "forceSize": want_len,
	}
	# (a) Settled individuals anchor BY NAME.
	if not force_generic:
		for settled: Dictionary in zc["settled"]:
			if String(settled["species"]) in zc["removed"]:
				continue
			var opts := base_opts.duplicate()
			opts["arcId"] = "saga_lost_one"
			opts["salt"] = "settled-" + String(settled["id"])
			opts["echoAnchor"] = {
				"domain": "fauna",
				"id": String(settled["species"]),
				"name": String(settled["name"]),
			}
			var cand := generate_saga(world_seed, coords,
				day, tier, opts)
			if not cand.is_empty() and _passes(cand, day):
				return _finalize(cand, {}, false)
			break
	# (b) Echo-first: an unconsumed memory here.
	if not force_generic:
		var echo := _echo_for_zone(coords, day)
		if not echo.is_empty():
			var arc_id := String(ECHO_ARC.get(
				String(echo["kind"]), ""))
			var dice := _dice("asks-echochance|"
				+ String(echo["id"]) + "|" + str(day))
			if not arc_id.is_empty() \
					and arc_id not in exclude \
					and dice.chance(0.65):
				var anchor := _echo_anchor(echo, zone)
				var in_census: bool = String(anchor["domain"]) \
					== "zone" \
					or String(anchor["id"]) in zone["censusFauna"] \
					or String(anchor["id"]) in zone["censusFlora"]
				if in_census and String(anchor["id"]) \
						not in zc["removed"]:
					var opts2 := base_opts.duplicate()
					opts2["arcId"] = arc_id
					opts2["salt"] = "echo-" + String(echo["id"])
					opts2["echoAnchor"] = anchor
					var raw := generate_saga(world_seed,
						coords, day, tier, opts2)
					if not raw.is_empty():
						var cand2 := _apply_echo_overlay(
							raw, echo)
						if _passes(cand2, day):
							return _finalize(cand2, echo,
								false)
	# (c) Rotation, personal anchors preferred.
	var personal_ids: Array[String] = []
	for sp: String in state["events"]["tamed"].keys():
		if int(state["events"]["tamed"][sp]) > 0 \
				and sp in zone["censusFauna"]:
			personal_ids.append(sp)
	var cands: Array = []
	for i in range(6):
		if cands.size() >= 3:
			break
		var opts3 := base_opts.duplicate()
		opts3["salt"] = "saga-" + str(i)
		var cand3 := generate_saga(world_seed, coords,
			day, tier, opts3)
		if cand3.is_empty() or not _passes(cand3, day):
			continue
		cands.append(cand3)
	if cands.is_empty():
		return {}
	var winner: Dictionary = cands[0]
	var is_personal := false
	if not force_generic and not personal_ids.is_empty():
		for cand4: Dictionary in cands:
			var target: Dictionary = cand4["steps"][0]["target"]
			if String(target["domain"]) == "fauna" \
					and String(target["id"]) in personal_ids:
				winner = cand4
				is_personal = true
				break
	return _finalize(winner, {}, is_personal)


func _echo_anchor(echo: Dictionary,
		zone: Dictionary) -> Dictionary:
	if not String(echo.get("species", "")).is_empty():
		var display := fauna_name(
			String(echo["species"])).to_lower()
		if not String(echo.get("individual", "")).is_empty():
			display = String(echo["individual"])
		return {"domain": "fauna",
			"id": String(echo["species"]), "name": display}
	if not String(echo.get("flora", "")).is_empty():
		return {"domain": "flora",
			"id": String(echo["flora"]),
			"name": flora_name(String(echo["flora"])).to_lower()}
	return {"domain": "zone", "id": String(echo["zoneKey"]),
		"name": String(zone["name"])}


func _anchor_tag(offer: Dictionary) -> String:
	var target: Dictionary = offer["steps"][0]["target"]
	return "anchor:" + String(offer["arc"]) + "|" \
		+ String(target["domain"]) + ":" + String(target["id"])


func _passes(offer: Dictionary, day: int) -> bool:
	var tags: Array = (offer["cooldownTags"] as Array).duplicate()
	tags.append(_anchor_tag(offer))
	for tag: String in tags:
		var window := ANCHOR_COOLDOWN_DAYS \
			if tag.begins_with("anchor:") \
			else OFFER_COOLDOWN_DAYS
		for entry: Dictionary in state["cooldowns"]:
			if String(entry["tag"]) == tag \
					and day - int(entry["day"]) < window:
				return false
	return true


func _finalize(offer: Dictionary, echo: Dictionary,
		personal: bool) -> Dictionary:
	var out := offer.duplicate(true)
	if personal:
		out["personalUsed"] = true
	if not echo.is_empty():
		out["echoUsed"] = {"kind": String(echo["kind"]),
			"echoId": String(echo["id"])}
	var tags: Array = (out["cooldownTags"] as Array).duplicate()
	tags.append(_anchor_tag(out))
	return {"offer": out, "tags": tags, "echo": echo}


# ------------------------------------------------------------------
# Latch: accept / track / evaluate (web latch.ts).
# ------------------------------------------------------------------

func can_accept() -> bool:
	return (state["active"] as Array).size() < MAX_ACTIVE_SAGAS


func accept_offer(offer_id: String, now_ms: int = -1) -> bool:
	if not can_accept():
		return false
	for offer: Dictionary in state["offers"]:
		if String(offer["id"]) != offer_id:
			continue
		var inst := offer.duplicate(true)
		inst["status"] = "active"
		inst["currentStep"] = 0
		inst["startDay"] = game_day(now_ms)
		inst.erase("stepStart")
		(state["offers"] as Array).erase(offer)
		(state["active"] as Array).append(inst)
		return true
	return false


func track_saga(saga_id: String) -> void:
	state["tracked"] = saga_id


func _counter_value(map_name: String, id: String) -> int:
	return int((state["events"][map_name] as Dictionary).get(
		id, 0))


func _baselines(step: Dictionary, inst: Dictionary,
		signals: Dictionary) -> Dictionary:
	var base: Dictionary = {}
	var goal: Dictionary = step["goal"]
	if String(goal["kind"]) == "PROPOSED":
		var signal_name := String(goal["signal_name"])
		var detail: Dictionary = goal["detail"]
		if signal_name == "resolveBranch":
			var choice := String(state["events"]["choices"].get(
				String(inst["id"]), ""))
			var bits := choice.split(":")
			if bits.size() == 2 and bits[0] == "cull":
				base["ev:culled:" + bits[1]] = \
					_counter_value("culled", bits[1])
			elif bits.size() == 2:
				var anchor_id := bits[1]
				if anchor_id == "herd" or anchor_id.is_empty():
					anchor_id = String(detail.get("anchor",
						step["target"]["id"]))
				base["ev:witnessed:" + anchor_id] = \
					_counter_value("witnessed", anchor_id)
			return base
		if signal_name == "echoResolve":
			var echo := _consumed_echo(inst)
			if not String(echo.get("species", "")).is_empty():
				base["ev:witnessed:" + String(echo["species"])] = \
					_counter_value("witnessed",
						String(echo["species"]))
			return base
		if COUNTER_FOR_SIGNAL.has(signal_name):
			var id := String(detail.get("species",
				detail.get("flora", "")))
			if not id.is_empty():
				var map_name := String(
					COUNTER_FOR_SIGNAL[signal_name])
				base["ev:" + map_name + ":" + id] = \
					_counter_value(map_name, id)
		if signal_name == "buildStructure":
			var total := 0
			for n: Variant in state["events"][
					"builtStructures"].values():
				total += int(n)
			base["ev:build:any"] = total
		return base
	var known: Dictionary = goal["goal"]
	if String(known["kind"]) == "ruinEnter":
		base["sig:ruins"] = int(signals.get("ruins", 0))
	if String(known["kind"]) == "glyphRuins":
		base["sig:glyphRuins"] = int(
			signals.get("glyphRuins", 0))
	return base


func _consumed_echo(inst: Dictionary) -> Dictionary:
	var used: Dictionary = inst.get("echoUsed", {})
	for echo: Dictionary in state["echoes"]:
		if String(echo["id"]) == String(used.get("echoId", "")):
			return echo
	return {}


## {satisfied, done, need, unit} — the same math the
## progress line reads, so card and latch never disagree.
func goal_status(step: Dictionary, inst: Dictionary,
		ctx: Dictionary) -> Dictionary:
	var day := game_day(int(ctx.get("now_ms", -1)))
	var step_start: Dictionary = inst.get("stepStart", {})
	var base: Dictionary = step_start.get("base", {})
	var step_day := int(step_start.get("day",
		inst.get("startDay", day)))
	var goal: Dictionary = step["goal"]
	if String(goal["kind"]) == "PROPOSED":
		var signal_name := String(goal["signal_name"])
		var detail: Dictionary = goal["detail"]
		var need := int(detail.get("count", 1))
		if COUNTER_FOR_SIGNAL.has(signal_name):
			var id := String(detail.get("species",
				detail.get("flora", "")))
			var map_name := String(COUNTER_FOR_SIGNAL[signal_name])
			var done := _counter_value(map_name, id) \
				- int(base.get("ev:" + map_name + ":" + id, 0))
			return {"satisfied": done >= need,
				"done": maxi(0, done), "need": need,
				"unit": String(step["target"].get("name",
					"done"))}
		if signal_name == "buildStructure":
			var total := 0
			for n: Variant in state["events"][
					"builtStructures"].values():
				total += int(n)
			var done2 := total - int(base.get("ev:build:any", 0))
			return {"satisfied": done2 >= 1,
				"done": maxi(0, done2), "need": 1,
				"unit": "grown"}
		if signal_name == "surveyPoints":
			var walked := 0
			for d: Variant in state["events"][
					"surveyedSpaces"].values():
				if int(d) >= step_day:
					walked += 1
			return {"satisfied": walked >= need,
				"done": walked, "need": need,
				"unit": "spaces walked"}
		if signal_name == "weatherWitness":
			var stamp: Dictionary = state["events"][
				"weatherWitnessed"].get(
				String(inst["zoneKey"]), {})
			var ok := String(stamp.get("mode", "")) \
				== String(detail.get("mode", "")) \
				and int(stamp.get("day", -1)) >= step_day
			return {"satisfied": ok, "done": 1 if ok else 0,
				"need": 1, "unit": String(detail.get(
					"mode", "named")) + " weather"}
		if signal_name == "revisitZone":
			var after := int(detail.get("afterDays", 0))
			var key := str(int(detail.get("zx", 0))) + "," \
				+ str(int(detail.get("zz", 0)))
			var visit: Dictionary = state["events"][
				"zoneVisits"].get(key, {})
			var last := int(visit.get("lastDay", -1))
			if key == String(ctx.get("zoneKey", "")):
				last = maxi(last, day)
			return {"satisfied": last >= step_day + after,
				"done": clampi(last - step_day, 0, after),
				"need": after, "unit": "days"}
		if signal_name == "chooseBranch":
			var made: bool = state["events"]["choices"].has(
				String(inst["id"]))
			return {"satisfied": made,
				"done": 1 if made else 0, "need": 1,
				"unit": "choice"}
		if signal_name == "resolveBranch":
			var choice := String(state["events"]["choices"].get(
				String(inst["id"]), ""))
			if choice.is_empty():
				return {"satisfied": false, "done": 0,
					"need": 1, "unit": "resolved"}
			var bits := choice.split(":")
			if bits.size() == 2 and bits[0] == "cull":
				var done3 := _counter_value("culled", bits[1]) \
					- int(base.get("ev:culled:" + bits[1], 0))
				return {"satisfied": done3 >= 1,
					"done": maxi(0, done3), "need": 1,
					"unit": String(step["target"].get(
						"name", "hunter")) + " culled"}
			var anchor_id := bits[1] if bits.size() == 2 else ""
			if anchor_id == "herd" or anchor_id.is_empty():
				anchor_id = String(detail.get("anchor",
					step["target"]["id"]))
			var done4 := _counter_value("witnessed", anchor_id) \
				- int(base.get("ev:witnessed:" + anchor_id, 0))
			return {"satisfied": done4 >= 1,
				"done": maxi(0, done4), "need": 1,
				"unit": "stood with them"}
		if signal_name == "echoResolve":
			var echo := _consumed_echo(inst)
			if echo.is_empty():
				return {"satisfied": false, "done": 0,
					"need": 1, "unit": "answered"}
			var visit2: Dictionary = state["events"][
				"zoneVisits"].get(String(echo["zoneKey"]), {})
			var last2 := int(visit2.get("lastDay", -1))
			if String(echo["zoneKey"]) \
					== String(ctx.get("zoneKey", "")):
				last2 = maxi(last2, day)
			var kind := String(echo["kind"])
			if kind == "deadAnchor":
				var ok2 := last2 > step_day
				return {"satisfied": ok2,
					"done": 1 if ok2 else 0, "need": 1,
					"unit": "marked"}
			if kind == "released_settled" \
					and not String(echo.get(
						"species", "")).is_empty():
				var done5 := _counter_value("witnessed",
					String(echo["species"])) - int(base.get(
					"ev:witnessed:" + String(echo["species"]), 0))
				return {"satisfied": done5 >= 1,
					"done": maxi(0, done5), "need": 1,
					"unit": "seen again"}
			var ok3 := last2 >= step_day
			return {"satisfied": ok3, "done": 1 if ok3 else 0,
				"need": 1, "unit": "answered"}
		return {"satisfied": false, "done": 0, "need": 1,
			"unit": "done"}
	var known: Dictionary = goal["goal"]
	var signals: Dictionary = ctx.get("signals", {})
	var kind2 := String(known["kind"])
	if kind2 == "ruinEnter":
		var done6 := int(signals.get("ruins", 0)) \
			- int(base.get("sig:ruins", 0))
		return {"satisfied": done6 >= 1,
			"done": maxi(0, done6), "need": 1,
			"unit": "ruin entered"}
	if kind2 == "glyphRuins":
		var need2 := int(known.get("count", 1))
		var done7 := int(signals.get("glyphRuins", 0)) \
			- int(base.get("sig:glyphRuins", 0))
		return {"satisfied": done7 >= need2,
			"done": maxi(0, done7), "need": need2,
			"unit": "glyphs read"}
	var sticky := {
		"heart": "heart reached",
		"zoneHybrid": "margin stood in",
		"zoneTier3": "wild country",
	}
	if sticky.has(kind2):
		var ok4 := bool(signals.get(kind2, false))
		return {"satisfied": ok4, "done": 1 if ok4 else 0,
			"need": 1, "unit": String(sticky[kind2])}
	if kind2 == "itemCount":
		var item_id := String(known.get("itemId", ""))
		var need3 := int(known.get("count", 1))
		var have := int((ctx.get("inventory", {}) as Dictionary)
			.get(item_id, 0))
		return {"satisfied": have >= need3,
			"done": mini(have, need3), "need": need3,
			"unit": String(BioForgeItemData.def_of(item_id)
				.get("name", item_id))}
	return {"satisfied": false, "done": 0, "need": 1,
		"unit": "done"}


func progress_text(step: Dictionary, inst: Dictionary,
		ctx: Dictionary) -> String:
	var status := goal_status(step, inst, ctx)
	var goal: Dictionary = step["goal"]
	if String(goal["kind"]) == "PROPOSED":
		var signal_name := String(goal["signal_name"])
		var lines := {
			"surveyPoints": str(status["done"]) + "/"
				+ str(status["need"]) + " spaces walked",
			"chooseBranch":
				"Choose — cull the hunter, or protect the herd",
			"echoResolve": "Answered ✓"
				if bool(status["satisfied"])
				else "Answer it at the anchor",
			"buildStructure": "Grown ✓"
				if bool(status["satisfied"])
				else "Grow a structure at home",
		}
		if lines.has(signal_name):
			return String(lines[signal_name])
		if signal_name == "revisitZone":
			if bool(status["satisfied"]):
				return "Returned ✓"
			var step_start: Dictionary = inst.get("stepStart", {})
			var step_day := int(step_start.get("day",
				inst.get("startDay", 0)))
			return "Return to " + String(inst["zoneName"]) \
				+ " on day " + str(step_day
				+ int(goal["detail"].get("afterDays", 0))) \
				+ " or later"
	return str(status["done"]) + "/" + str(status["need"]) \
		+ " " + String(status["unit"]) \
		+ (" ✓" if bool(status["satisfied"]) else "")


func choice_labels(inst: Dictionary,
		step: Dictionary) -> Array:
	var goal: Dictionary = step["goal"]
	if String(goal.get("signal_name", "")) != "chooseBranch":
		return []
	var anchor_name := "the herd"
	for entry: Dictionary in inst["steps"]:
		if String(entry["beat"]) == "anchor":
			anchor_name = String(entry["target"]["name"])
	var out: Array = []
	for option: String in goal["detail"].get("options", []):
		var bits := option.split(":")
		if bits[0] == "cull":
			out.append({"value": option, "label":
				"Cull the " + String(step["target"]["name"])})
			continue
		out.append({"value": option, "label":
			"Protect the " + anchor_name})
	return out


## Evaluate active sagas once (web evaluateAsks):
## baseline, advance one step, complete, or fail into
## a dead-anchor echo. Returns grants + notices.
func evaluate(ctx: Dictionary) -> Dictionary:
	var day := game_day(int(ctx.get("now_ms", -1)))
	var outcome := {"grants": [], "advanced": [],
		"completed": [], "deadAnchors": [],
		"changed": false}
	var signals: Dictionary = ctx.get("signals", {})
	var next_active: Array = []
	for inst: Dictionary in state["active"]:
		var steps: Array = inst["steps"]
		var current := int(inst["currentStep"])
		var anchor: Dictionary = steps[0]["target"] \
			if not steps.is_empty() else {}
		var anchor_died := String(anchor.get("domain", "")) \
			== "fauna" and int(state["events"]["lastCullDay"]
			.get(String(anchor["id"]), -1)) \
			>= int(inst["startDay"])
		if anchor_died:
			(state["echoes"] as Array).append(write_echo(
				String(ctx.get("worldSeed", "")),
				"deadAnchor",
				Vector2i(int(inst["zx"]), int(inst["zz"])),
				day, String(anchor["id"]), "",
				String(inst["id"])))
			state["events"]["resolutions"][String(inst["id"])] \
				= "deadAnchor"
			(outcome["deadAnchors"] as Array).append({
				"sagaId": String(inst["id"]),
				"name": String(anchor["name"]),
				"zoneName": String(inst["zoneName"])})
			outcome["changed"] = true
			continue
		if current >= steps.size():
			_complete(inst, day, ctx, outcome)
			continue
		var step: Dictionary = steps[current]
		var step_start: Dictionary = inst.get("stepStart", {})
		if step_start.is_empty() \
				or int(step_start.get("n", -1)) != current:
			var baselined := inst.duplicate(true)
			baselined["stepStart"] = {
				"n": current, "day": day,
				"base": _baselines(step, inst, signals)}
			next_active.append(baselined)
			outcome["changed"] = true
			continue
		var status := goal_status(step, inst, ctx)
		if not bool(status["satisfied"]):
			next_active.append(inst)
			continue
		if current >= steps.size() - 1:
			_complete(inst, day, ctx, outcome)
			continue
		var advanced := inst.duplicate(true)
		advanced["currentStep"] = current + 1
		advanced.erase("stepStart")
		next_active.append(advanced)
		(outcome["advanced"] as Array).append({
			"sagaId": String(inst["id"]),
			"title": String(inst["title"]),
			"stepTitle": String(steps[current + 1]["title"])})
		outcome["changed"] = true
	state["active"] = next_active
	var tracked := String(state.get("tracked", ""))
	if not tracked.is_empty():
		var still := false
		for inst2: Dictionary in next_active:
			if String(inst2["id"]) == tracked:
				still = true
		if not still:
			state["tracked"] = ""
			outcome["changed"] = true
	return outcome


func _complete(inst: Dictionary, day: int,
		ctx: Dictionary, outcome: Dictionary) -> void:
	for item: Dictionary in inst["reward"]["items"]:
		(outcome["grants"] as Array).append(item.duplicate())
	state["events"]["resolutions"][String(inst["id"])] \
		= "completed"
	(state["completed"] as Array).append({
		"id": String(inst["id"]), "day": day,
		"title": String(inst["title"]),
		"zoneName": String(inst["zoneName"])})
	(outcome["completed"] as Array).append({
		"sagaId": String(inst["id"]),
		"title": String(inst["title"]),
		"zoneName": String(inst["zoneName"])})
	outcome["changed"] = true
	# Zone consequences keyed on the resolution beat
	# (web completeSaga): planting thickens, the branch
	# choice thins the hunter or fattens the herd.
	for step: Dictionary in inst["steps"]:
		if String(step["beat"]) != "resolution":
			continue
		var goal: Dictionary = step["goal"]
		if String(goal["kind"]) != "PROPOSED":
			continue
		var signal_name := String(goal["signal_name"])
		if signal_name == "plantFlora":
			shift_abundance(String(inst["zoneKey"]),
				String(goal["detail"].get("flora", "")), 1.5)
		if signal_name == "resolveBranch":
			var choice := String(state["events"]["choices"]
				.get(String(inst["id"]), ""))
			var bits := choice.split(":")
			if bits.size() == 2 and bits[0] == "cull":
				shift_abundance(String(inst["zoneKey"]),
					bits[1], 0.5)
				continue
			var anchor_id := bits[1] if bits.size() == 2 else ""
			if anchor_id == "herd" or anchor_id.is_empty():
				anchor_id = String(goal["detail"].get(
					"anchor", step["target"]["id"]))
			shift_abundance(String(inst["zoneKey"]),
				anchor_id, 1.5)
	# An echo-consumed saga closes the ledger.
	var consumed := _consumed_echo(inst)
	if not consumed.is_empty():
		(state["echoes"] as Array).append(write_echo(
			String(ctx.get("worldSeed", "")), "answered",
			Vector2i(int(inst["zx"]), int(inst["zz"])), day,
			String(consumed.get("species", "")),
			String(consumed.get("flora", "")),
			String(inst["id"])))
