class_name BioForgeDeparture
extends RefCounted
## THE DEPARTURE (web finale.ts + awChapters.ts +
## THE_DEPARTURE.md, Adam 2026-10-15): knowing first,
## answering second. Five Fate Fragments from grand
## ruin hearts assemble the chapter that names this
## world's fate; only then does the family's road open.
##
## THE LAWS:
## - Discovery seal: preparation is free (pay the
##   portal bill, plant and tend the stalk, choose the
##   scar's stance, stand before the Presence), but the
##   ACT — depart, visit, climb, descend, step through
##   — waits until "What Happened Here" is discovered.
## - Before discovery the road is never named: no fate,
##   no family, no chapter title leaks into the log.
## - Companions stay home. Departure latches and the
##   way stands open; the other side is deliberately
##   undesigned (parked) and nothing here invents it.
## - The scar's motive latches once, ever, per world.
## - One optional save key (`questSignals`); the save
##   format stays version 1, old saves read as empty.
##
## Executors are pure-ish: they read the pouch, deduct
## through it, mutate only this office (plus the
## memorial structure dict they are handed), and return
## {outcome, title, body} for main to voice. That is
## what makes the roads driven-testable headless.

const FRAGMENTS_NEEDED := 5
const STALK_TENDS_TO_GROW := 4
const TEND_COST := {"basic_compost": 2, "dew_essence": 1}
const SEED_VARIETY: Array[String] = [
	"seed_lantern_fern", "seed_sap_weaver",
	"seed_petal_mill", "seed_snap_trap",
	"seed_bell_bloom", "seed_bounce_shroom",
]
const SEED_KINDS_NEEDED := 3
# The portal bill (web finale.ts PORTAL_BILL): each
# part is payable on its own address, all payable
# parts settle in one address.
const PORTAL_BILL: Array = [
	["heart", "Re-heart the ring", "prismatic_core", 2],
	["aim", "Re-aim the ring", "lodestone_plate", 4],
	["bind", "Rebind what time ate", "living_thread", 3],
]
# Curiosity's price (web SCAR_PRICE): passage
# protections, paid once. Revenge pays nothing.
const SCAR_PRICE := {
	"carapace_scale": 6, "cinder_scale": 4,
	"saltglass_shard": 3, "living_thread": 2,
}
const ROAD_ROWS := {
	"follow": "Repair the Portal|Find the station they left in the grand ruins, and make its ring whole.",
	"answer": "The Visit, and the Tunnel That Doesn't Stop|Go to them. Say goodbye. Grow the deep way down and through.",
	"honor": "The Beanstalk|Raise the memorial. Plant the stalk, tend it, and climb.",
	"confront": "Through the Scar|Find the scar they left in the deep rooms — and choose how you step through.",
}
const ROAD_TEXT := {
	"follow": "The station they left stands in the grand ruins, its ring broken by time. Mend it — a heart, an aim, a binding — and step through after them.",
	"answer": "They are still here, changed. Go to them. Say goodbye. Then grow the deep way down and through, on the recipe they give you.",
	"honor": "There is no one to follow and no one to fight — only to honor. Raise the memorial, plant the stalk, tend it day by day, and climb.",
	"confront": "The scar they left waits in the deep rooms. How you step through it — after them, or reading it as you go — is yours to choose, once.",
}
const SEALED_LINE := "Your world's road is written " \
	+ "here — once you know whose it was. Five " \
	+ "fragments are still out there, kept in the " \
	+ "hearts of grand ruins, waiting to tell you."
const GENERAL_TEXT := "Every world keeps a way out " \
	+ "of itself. Knowing what happened here comes " \
	+ "first; the road answers second. Whatever waits " \
	+ "on the other side, your companions stay home — " \
	+ "the crossing is yours alone."

# Chapter rows: fate|name|body (web awChapters.ts,
# verbatim; the chapter names the fate outright, so
# these rows are only ever read after discovery).
const CHAPTER_ROWS: Array[String] = [
	"gardeners|The Gardeners|They were gardeners, and this world was their garden. They came from somewhere colder and darker, carrying seeds the way your people carry tools, and they grew everything you have ever touched here — the lantern-ferns first, for light; the hearth-dogs, for company; the valleys and the rootwoods and the deep green order of it, all of it composed, all of it tended. Nothing here is wild the way you mean wild. It is a garden whose gardeners stood up one season, in the middle of planting, and went home. Why, the stones do not say; there is no ruin of war here, no scar of sickness, only work set down gently, by hands that meant to return by spring. Perhaps spring, where they went, has not come yet. Until it does, the garden keeps growing in their shapes — and now, a little, in yours.",
	"crash|The Crash|They did not choose this world. Their vessel came down the way a tree comes down — all at once, and in pieces, along a long scar of country the far zones still remember. There was one crew. There was one bad week: the landing, the fire, the count of who was left. And then, because they were who they were, there was the long second story — the years of growing shelter out of wreckage, of teaching a broken ship’s gardens to live in open soil, of making a home because no rescue was ever coming to make one for them. The ruins are not temples. They are the rooms of people being stubborn in the particular way of the shipwrecked: everything repaired, everything repurposed, everything kept one season too long. They are gone now, the way crews go. But they were not lost. Read the stones right and they say so themselves: not lost. Landed.",
	"long_experiment|The Long Experiment|This world was a laboratory, and everything living in it — everything — is a result. The Precursors did not garden here for beauty. They posed questions in flesh: how tame can a hunter be bred, and still be a hunter? How much of a people can you grow into a plant before it stops being either? The tameable things you love are the experiments that pleased them. The lantern-fern is a lamp they published. The dog at your hearth is a colleague’s side project, and the things in the far zones, the ones that do not please anybody, are the results nobody signed. In the end the experiment simply… concluded. The staff withdrew in good order, the way staff do, leaving the apparatus running because stopping it would have been the one unethical act left available. The apparatus is running still. You are walking around inside somebody’s data. Be kind to it; some of it can read.",
	"evacuation|The Evacuation|They left in a hurry, and the hurry is written on everything: meals mid-table, projects mid-growth, doors left open behind people who did not expect to be gone long and did not expect to be gone forever, somehow both. For a long time the stones will not tell you what they were fleeing, because the people fleeing did not waste time writing it down. Then you walk far enough out, and you stop needing to be told. The wild country is the reason. Something in the shape of this world — in its deep zones, its hungry valleys, its weather with opinions — was becoming the kind of place the Precursors could no longer keep. So they did the arithmetic that every people in their story eventually does, and they chose each other over the garden. The ruins are not a defeat. They are what love looks like when it has to pack quickly.",
	"becoming|The Becoming|Nobody died here, and nobody left. That is the thing the stones have been trying to tell you, in every ruin that feels less built than grown: the Precursors are not gone. They put down their tools the way a tree puts down nothing at all, and they became what they had been growing toward for centuries — rooted, patient, distributed through the living country like a thought through a mind. The Living Valleys are not named kindly by accident. Some of what watches you there is curious in a way animals are not. Some of the oldest rootwoods keep arrangements no weather made. They traded hands for this, and voices for this, and the small brief shape of a single life for the long green one — and the trade was not a tragedy to them. It was graduation. When the valley reaches for you, grower, understand what is reaching: the gardeners, still gardening, with the only hands they have left.",
	"war|The War|They destroyed themselves, and the world has been politely not mentioning it in every meadow you have ever crossed. The Precursors of this world were gardeners who learned — late, and from each other — that anything grown can be aimed. Root-walls became fortifications. Tamed hunters became arguments. There are zones out there that are not country at all but old battlefields, where nothing tameable will settle to this day because the soil remembers instructions. The ruins are scarred because the war was fought with living things, and living things scar. There was no enemy from the sky, no sickness, no verdict of the deep zones: just a people who disagreed about the garden until the garden was the weapon and then the wound. They are gone the way fires go out. What is left is the proof, in green and stone, that it can happen to anyone who grows things — which is to say, grower, it is left as a warning addressed to you.",
	"sickness|The Sickness|The terrible thing about this world’s ending is how tidy it is. They were not driven out and they did not fall to any war. A sickness came — the grown kind, the kind their own medicine could not outgrow because it grew the way their medicine did — and it took them in one season, in their houses, at their work. Projects stand finished. Tools lie down mid-task, set there carefully, by hands that expected to pick them up in an hour. The ruins are quarantined not by any authority but by habit: the last of them cleaned as they went, the way you tidy a room for whoever comes next. Nobody came next, for a very long time. Then you did. If the stones seem gentle here, it is because the people who carved them spent their last season being gentle on purpose, with the whole of their strength. Sit in their houses respectfully. They kept them for you without ever knowing your name.",
	"taken_out|Taken Out|The Precursors did not end. They were ended. Read the damage in the deep rooms with your new eyes and the shape of it resolves: the scars do not match any grown weapon, any weather, any war the gardeners could have fought among themselves. Something else came to this world — a third party in a story you thought had two — and it did its work thoroughly and left no forwarding address and no ruins of its own. The Precursors were not the top of anything. They were a garden in somebody else’s path. The stones do not know the strangers’ names, because the strangers never stayed to be named; they are the only blank in a world where everything else can be read. Whether they are still out there, the chapter cannot tell you. The chapter can only tell you the one thing the survivors carved, over and over, in the deepest rooms, like a note left on a door: it was not us. Remember that it was not us.",
	"uplift|The Uplift|Of all the ways a world can end, this is the kind one. They were visited — as, the stones say, they had once visited others — by a people older and stranger than themselves, who looked at the garden and the gardeners and offered them the one gift gardeners cannot grow: more garden, elsewhere, forever. And the Precursors, being who they were, said yes. The ruins are orderly because the leaving was orderly: stores distributed, experiments settled into self-tending, the dog left where a dog could decide for itself, everything watered one last time. There is gratitude in these stones so plain it embarrasses the carver, and no grief at all that is not the ordinary grief of a doorway. They were not taken and they did not flee. They were invited, and they went, the way seeds go when the wind finally offers. Somewhere, the gardeners are gardening. It is not impossible that they are proud of how theirs has kept.",
	"departure|The Departure|This was a hometown, and one day the town left. Not fled — the stones are clear about the difference, and proud of it — but departed, in good order and by their own road, through the grown stations whose rings still stand in the grand ruins. A people who had been native here since before their own records simply decided, together, over years of argument nobody won and everybody survived, that their story belonged somewhere else now. They packed like gardeners: cuttings taken, seeds banked, the wild things released from every obligation, the tame things given the choice — and the record notes, with a plainness that undoes you, how many of the tame things chose to stay. You have met their descendants at your own hearth. The stations stand open and patient because leaving well means leaving the road in repair for whoever comes after. It was never a disaster site, grower. It is a house whose family moved away, kept clean by everyone who loved it.",
	"return_to_water|Return to Water|They went back to the water, and the water has been keeping their secret in every pond you have ever waded. The Precursors of this world were never quite as land-bound as their ruins suggest; the rivers were their first roads and the deep places their first country. When the change came — and the stones, unusually, call it a homecoming and not a loss — they unmade their land-lives the way they had made everything: slowly, by growing. They dissociated from their tools, their houses, their own shapes, season by season, until what had been a people of growers was a presence in the bright water, remembering being hands the way you remember a dream at breakfast. The ruins drowned because the water rose to meet them halfway, like family. Are they still present? The pond things know your step before you take it. The chapter will not say more than that. Some stories the world keeps in the first person.",
]
# Ruin lore rows: fate|shallow|deep|heart (web
# ruinInterior.ts RUIN_LORE, verbatim).
const LORE_ROWS: Array[String] = [
	"gardeners|They grew this place the way you grow a garden — patiently, and meaning it to outlive them.|The roots remember hands. Whatever the Gardeners planted here, they expected to come back and prune it.|At the heart, a seed the size of a fist, still warm. They left in the middle of planting.",
	"crash|Scorch marks and torn bulkheads. Whatever fell here fell fast, and from very far up.|Cargo, still strapped down. They survived the fall — the record just stops, mid-sentence, a week later.|The heart is a flight recorder, still turning. It has been recording the silence for centuries.",
	"long_experiment|Everything is labeled. Everything is measured. The experiment outlived the experimenters.|Observation slits in every wall. Something here was watched for a very long time — or something was watching.|At the heart, one final entry: 'Subject has begun observing back. Recommend—' It ends there.",
	"evacuation|They left in order. Beds made, tools hung, doors shut. Only the leaving was sudden.|Lists on the walls: names, checked off one by one. Near the end, the checks get shaky.|At the heart, a single uncrossed name — and a chair facing the door, as if someone sat down to wait.",
	"becoming|The walls are not quite stone anymore. Neither are they quite anything else.|Furniture mid-change — a table becoming root, a door becoming wing. They didn't flee the change. They chose it.|At the heart, shapes that might have been people, reaching up like saplings toward a sun they became part of.",
	"war|Scorched stone, split pillars. Whatever happened here was done on purpose, by professionals.|Barricades facing inward. In the end they weren't fighting the world. They were fighting each other.|At the heart, two banners, long rotted, planted in the same stone. Neither side won. The stone did.",
	"sickness|Sealed doors, marked with care. Someone was trying very hard not to spread something.|Rows of beds, all empty, all made. The sickness took them gently, or took them elsewhere — the care never stopped.|At the heart, a garden of white flowers that grow nowhere else, in careful rows over what the beds couldn't hold.",
	"taken_out|No damage. No disorder. Everything simply stops, like a song cut off mid-note.|Meals half-eaten, tools mid-task — everywhere the same story: they were here, and then, all at once, they were not.|At the heart, a circle of seats around nothing at all — the exact center of whatever took them.",
	"uplift|Everything reaches: towers toward the canopy, carvings toward the sky. They were building toward something.|Lessons carved at child height, then higher, then higher. They were teaching something to grow up and leave.|At the heart, an empty cradle the size of a house, aimed at the stars. Whatever they raised here, it left.",
	"departure|Packed, inventoried, sealed. The tidiest ending a people can write for themselves.|Instructions left for whoever finds this place: how things work, what to avoid. They expected an audience.|At the heart, a manifest: everything accounted for, every soul signed out — and one line added later, in a different hand: 'Thank you.'",
	"return_to_water|Waterlines on every wall, and everything green with the memory of the flood they chose.|They carved channels to invite the water in, room by room. This wasn't a disaster. It was a homecoming.|At the heart, a pool that never dries, and in it, reflections of people who are not standing there.",
]

var state: Dictionary = {}


func _init() -> void:
	state = empty_state()


static func empty_state() -> Dictionary:
	return {
		"finaleFamily": "", "departed": false,
		"discovered": false,
		"finaleRepair": {"heart": false, "aim": false,
			"bind": false},
		"finaleVisit": false, "finaleMotive": "",
		"finaleScarPaid": false,
		"ruins": [], "glyphRuins": [],
		"heart": false, "hybrid": false, "tier3": false,
		"families": [], "trackedId": "",
	}


func from_dict(record: Dictionary) -> void:
	state = empty_state()
	if record.is_empty():
		return
	for key: String in state.keys():
		if record.has(key):
			state[key] = record[key]
	var repair: Dictionary = state["finaleRepair"]
	for part: Array in PORTAL_BILL:
		if not repair.has(String(part[0])):
			repair[String(part[0])] = false


func to_dict() -> Dictionary:
	return state.duplicate(true)


# ------------------------------------------------------------------
# Fate, family, discovery.
# ------------------------------------------------------------------

static func family_of_fate(fate: String) -> String:
	return String(BioForgeStructures.FATE_FAMILY.get(
		fate, "follow"))


static func chapter_for(fate: String) -> Dictionary:
	for row: String in CHAPTER_ROWS:
		var parts := row.split("|")
		if parts[0] == fate:
			return {"fate": fate, "name": parts[1],
				"body": parts[2]}
	return {"fate": fate, "name": "What Happened Here",
		"body": ""}


static func lore_line(fate: String, band: String) -> String:
	var bands := {"shallow": 1, "deep": 2, "heart": 3}
	for row: String in LORE_ROWS:
		var parts := row.split("|")
		if parts[0] == fate:
			return parts[int(bands.get(band, 1))]
	return lore_line("gardeners", band)


## The world's fate is seed law; main stamps it once
## the seed is known. Family derives, never chosen.
func stamp_world(world_seed: String) -> String:
	var fate := BioForgeStructures.fate_for_world(world_seed)
	state["finaleFamily"] = family_of_fate(fate)
	return fate


func family() -> String:
	return String(state.get("finaleFamily", ""))


func discovered() -> bool:
	return bool(state.get("discovered", false))


func departed() -> bool:
	return bool(state.get("departed", false))


func finale_visit() -> bool:
	return bool(state.get("finaleVisit", false))


## Five fragments complete the set: discovery latches
## (once) and the chapter may finally be read. Returns
## true only on the latching call, for the notice.
func note_fragments(count: int) -> bool:
	if discovered() or count < FRAGMENTS_NEEDED:
		return false
	state["discovered"] = true
	return true


## The road, seal-safe: before discovery this returns
## the sealed line and NO family/fate naming.
func road_view(world_seed: String, fragments: int) -> Dictionary:
	var fate := BioForgeStructures.fate_for_world(world_seed)
	if not discovered():
		return {
			"sealed": true, "fragments": fragments,
			"needed": FRAGMENTS_NEEDED,
			"title": "The Departure", "body": SEALED_LINE,
			"general": GENERAL_TEXT,
		}
	var fam := family_of_fate(fate)
	var road: Array = String(ROAD_ROWS[fam]).split("|")
	var chapter := chapter_for(fate)
	return {
		"sealed": false, "fragments": fragments,
		"needed": FRAGMENTS_NEEDED,
		"family": fam, "fate": fate,
		"chapter_name": String(chapter["name"]),
		"chapter_body": String(chapter["body"]),
		"title": String(road[0]), "todo": String(road[1]),
		"body": String(ROAD_TEXT[fam]),
		"general": GENERAL_TEXT,
		"departed": departed(),
		"progress": road_progress(),
	}


## Standing progress on the family's road, in words.
func road_progress() -> String:
	var fam := family()
	if departed():
		return "Departed — the way stands open."
	if fam == "follow":
		var done: Array[String] = []
		for part: Array in PORTAL_BILL:
			var mark := "✓" if bool(state["finaleRepair"]
				[String(part[0])]) else "·"
			done.append(mark + " " + String(part[1]))
		return "\n".join(done)
	if fam == "answer":
		return "✓ The visit is made; the deep recipe is yours." \
			if finale_visit() else \
			"· The visit waits. Then the deep tunnel."
	if fam == "confront":
		var motive := String(state.get("finaleMotive", ""))
		if motive.is_empty():
			return "· The choice waits at the scar."
		if motive == "revenge":
			return "Stance chosen: pursuit. The scar waits."
		return "Stance chosen: curiosity. " + (
			"The price is paid; the way is grown."
			if bool(state["finaleScarPaid"]) else
			"The passage price waits.")
	return "The memorial keeps the count: plant, tend, climb."


# ------------------------------------------------------------------
# Signal writers (Asks Back known goals + quest lines).
# ------------------------------------------------------------------

func note_ruin_entered(ruin_id: String) -> void:
	if ruin_id.is_empty():
		return
	if ruin_id not in state["ruins"]:
		(state["ruins"] as Array).append(ruin_id)


func note_glyph_read(ruin_id: String) -> void:
	if ruin_id.is_empty():
		return
	if ruin_id not in state["glyphRuins"]:
		(state["glyphRuins"] as Array).append(ruin_id)


func note_heart() -> void:
	state["heart"] = true


func note_country(family_id: String, hybrid: bool,
		tier3: bool) -> void:
	if not family_id.is_empty() \
			and family_id not in state["families"]:
		(state["families"] as Array).append(family_id)
	if hybrid:
		state["hybrid"] = true
	if tier3:
		state["tier3"] = true


## The known-goal read Asks Back evaluates against.
func signals() -> Dictionary:
	return {
		"ruins": (state["ruins"] as Array).size(),
		"glyphRuins": (state["glyphRuins"] as Array).size(),
		"heart": bool(state["heart"]),
		"zoneHybrid": bool(state["hybrid"]),
		"zoneTier3": bool(state["tier3"]),
	}


# ------------------------------------------------------------------
# Ruin loot: heart + cache (web useToolInteractions).
# ------------------------------------------------------------------

## The artifact heart: shards + essence always, a Fate
## Fragment only from a grand ruin's heart. One-shot
## per entry is main's structure removal.
static func heart_loot(tier: String) -> Array:
	var lines: Array = [["precursor_shard", 2],
		["dew_essence", 2]]
	if tier == "grand":
		lines.append(["aw_fragment", 1])
	return lines


const CACHE_POOLS := {
	"shallow": ["resin_sap", "soft_fiber",
		"dew_essence", "carapace_scale"],
	"mid": ["resin_sap", "dew_essence",
		"carapace_scale", "sunshard"],
	"deep": ["carapace_scale", "dew_essence",
		"sunshard", "violet_prism"],
}
const CACHE_SUBASSEMBLIES: Array[String] = [
	"resonant_antenna_fan", "sonar_receiver",
	"chitin_housing", "biolume_power_cell",
]


## Deterministic cache loot by cache id + band (web):
## same cache, same contents, every visit until taken.
static func cache_loot(cache_id: String,
		band: String) -> Array:
	var pool: Array = CACHE_POOLS.get(band,
		CACHE_POOLS["shallow"])
	var picks := 2 if band == "shallow" else 3
	var rng := BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(
			"cache|" + cache_id + "|" + band))
	var merged: Dictionary = {}
	var order: Array[String] = []
	for i in range(picks):
		var item_id := String(pool[rng.pick_index(pool.size())])
		var count := rng.int_range(1, 2)
		if not merged.has(item_id):
			order.append(item_id)
		merged[item_id] = int(merged.get(item_id, 0)) + count
	if band == "deep" and rng.chance(0.25):
		var sub := CACHE_SUBASSEMBLIES[rng.pick_index(
			CACHE_SUBASSEMBLIES.size())]
		if not merged.has(sub):
			order.append(sub)
		merged[sub] = int(merged.get(sub, 0)) + 1
	var lines: Array = []
	for item_id: String in order:
		lines.append([item_id, int(merged[item_id])])
	return lines


# ------------------------------------------------------------------
# Road executors. Each returns {outcome, title, body};
# main voices it and refreshes the pouch. Preparation
# never checks the seal; the act always does.
# ------------------------------------------------------------------

func _open() -> Dictionary:
	return {"outcome": "open", "title": "The Way Stands Open",
		"body": "You have already departed. The road "
			+ "remembers you; what is on the other side "
			+ "is still yours to discover."}


func _sealed_act(what: String) -> Dictionary:
	return {"outcome": "sealed", "title": "Not Yet",
		"body": what + " waits until you know what "
			+ "happened here. Five fragments, from five "
			+ "grand hearts, and the chapter can be read."}


static func _item_name(item_id: String) -> String:
	return String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))


static func _cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id: String in cost.keys():
		parts.append(_item_name(item_id) + " ×"
			+ str(int(cost[item_id])))
	return ", ".join(parts)


## FOLLOW: address the portal ring. Payable parts
## settle together; a whole ring departs only past
## the discovery seal.
func address_portal(inventory: BioForgeInventory) -> Dictionary:
	if departed():
		return _open()
	var repair: Dictionary = state["finaleRepair"]
	var whole := true
	for part: Array in PORTAL_BILL:
		if not bool(repair[String(part[0])]):
			whole = false
	if whole:
		if not discovered():
			return _sealed_act("Stepping through")
		state["departed"] = true
		return {"outcome": "depart",
			"title": "Through the Ring",
			"body": "The ring holds. You step through "
				+ "after them — and your companions stay "
				+ "home, where the garden keeps them. "
				+ "The way stands open behind you."}
	var paid: Array[String] = []
	var missing: Array[String] = []
	for part: Array in PORTAL_BILL:
		if bool(repair[String(part[0])]):
			continue
		var item_id := String(part[2])
		var count := int(part[3])
		if inventory.has(item_id, count):
			inventory.deduct(item_id, count)
			repair[String(part[0])] = true
			paid.append(String(part[1]))
			continue
		missing.append(String(part[1]) + " ("
			+ _item_name(item_id) + " ×" + str(count) + ")")
	if not paid.is_empty():
		var body := "Paid: " + ", ".join(paid) + "."
		if missing.is_empty():
			body += " The ring is whole. Address it " \
				+ "again when you are ready to step through."
		else:
			body += " Still wanting: " \
				+ ", ".join(missing) + "."
		return {"outcome": "pay", "title": "The Ring Mends",
			"body": body}
	return {"outcome": "wait", "title": "The Ring Waits",
		"body": "The station's ring is broken in three "
			+ "ways. It wants: " + ", ".join(missing)
			+ ". Mending is preparation — it may be done "
			+ "before you know whose road this was."}


## ANSWER: address the Presence. Found early, the
## goodbye still waits for knowing; the visit gifts
## the deep tunnel recipe (forge finale_visit).
func address_presence() -> Dictionary:
	if departed():
		return {"outcome": "gone", "title": "The Presence",
			"body": "You have already said goodbye, and "
				+ "gone the deep way down."}
	if not discovered():
		return {"outcome": "notyet", "title": "The Presence",
			"body": "Something vast and patient regards "
				+ "you. It is not time — not until you "
				+ "know what happened here. It will wait. "
				+ "It is very good at waiting."}
	if finale_visit():
		return {"outcome": "after", "title": "The Presence",
			"body": "The goodbye is said. The deep recipe "
				+ "is yours; the tunnel that doesn't stop "
				+ "waits to be grown."}
	state["finaleVisit"] = true
	return {"outcome": "visit", "title": "The Visit",
		"body": "You go to them, and say goodbye. What "
			+ "answers is not words — it is a recipe, "
			+ "pressed into you like a seed: the Deep "
			+ "BioTunnel, the way down and through. "
			+ "Grow it when you are ready."}


## ANSWER: descend the deep tunnel mouth. Growing it
## was preparation; descending is the sealed act.
func address_deep_tunnel() -> Dictionary:
	if departed():
		return _open()
	if not discovered():
		return _sealed_act("Descending")
	state["departed"] = true
	return {"outcome": "descend",
		"title": "Down, and Through",
		"body": "The tunnel does not stop. You descend "
			+ "past the world's roots, alone — your "
			+ "companions stay home in the garden. "
			+ "The way stands open behind you."}


## HONOR: address the memorial. Plant three seed
## kinds, tend once a world-day, climb past the seal.
## Stalk state rides the structure dict, so the parked
## snapshot persists it whole (web memorial entity).
func address_memorial(structure: Dictionary,
		inventory: BioForgeInventory,
		world_day: int) -> Dictionary:
	if departed():
		return _open()
	var stalk: Dictionary = structure.get("memorial", {})
	if not bool(stalk.get("stalkPlanted", false)):
		var held: Array[String] = []
		for seed_id: String in SEED_VARIETY:
			if inventory.has(seed_id):
				held.append(seed_id)
		if held.size() < SEED_KINDS_NEEDED:
			return {"outcome": "wait",
				"title": "The Memorial",
				"body": "The ring of stones waits for a "
					+ "stalk. Planting wants three "
					+ "different seed kinds in hand; you "
					+ "carry " + str(held.size()) + "."}
		var planted: Array[String] = []
		for seed_id: String in held.slice(0, SEED_KINDS_NEEDED):
			inventory.deduct(seed_id, 1)
			planted.append(_item_name(seed_id))
		structure["memorial"] = {
			"stalkPlanted": true, "stalkTends": 0,
			"lastTendDay": -1}
		return {"outcome": "plant",
			"title": "The Stalk Is Planted",
			"body": "Three kinds in one hole: "
				+ ", ".join(planted)
				+ ". Tend it day by day — "
				+ str(STALK_TENDS_TO_GROW)
				+ " tendings to climbing height."}
	var tends := int(stalk.get("stalkTends", 0))
	if tends >= STALK_TENDS_TO_GROW:
		if not discovered():
			return _sealed_act("Climbing")
		state["departed"] = true
		return {"outcome": "climb", "title": "The Climb",
			"body": "Hand over hand, up the stalk you "
				+ "tended, past the weather. Your "
				+ "companions stay home below, in the "
				+ "garden that keeps them. The way "
				+ "stands open behind you."}
	if int(stalk.get("lastTendDay", -1)) >= world_day:
		return {"outcome": "tend-wait",
			"title": "The Stalk Rests",
			"body": "Tended today already. It grows at "
				+ "its own pace — " + str(tends) + "/"
				+ str(STALK_TENDS_TO_GROW)
				+ " tendings. Come back tomorrow."}
	for item_id: String in TEND_COST.keys():
		if not inventory.has(item_id, int(TEND_COST[item_id])):
			return {"outcome": "wait",
				"title": "The Stalk Is Hungry",
				"body": "Tending wants "
					+ _cost_text(TEND_COST)
					+ ", once a day. The stalk waits; "
					+ "so do the honored."}
	for item_id: String in TEND_COST.keys():
		inventory.deduct(item_id, int(TEND_COST[item_id]))
	stalk["stalkTends"] = tends + 1
	stalk["lastTendDay"] = world_day
	structure["memorial"] = stalk
	return {"outcome": "tend", "title": "Tended",
		"body": "Compost and dew, worked in by hand. "
			+ "The stalk stands taller — "
			+ str(tends + 1) + "/"
			+ str(STALK_TENDS_TO_GROW) + " tendings."}


## CONFRONT: the stance latches once, ever. Choosing
## is preparation and free before discovery.
func choose_motive(motive: String) -> bool:
	if motive not in ["revenge", "curiosity"]:
		return false
	if not String(state.get("finaleMotive", "")).is_empty():
		return false
	state["finaleMotive"] = motive
	return true


func motive() -> String:
	return String(state.get("finaleMotive", ""))


## CONFRONT: address the scar. No stance yet asks the
## choice (main/panel presents it); revenge steps
## through past the seal; curiosity pays once, then
## descends past the seal.
func address_scar(inventory: BioForgeInventory) -> Dictionary:
	if departed():
		return _open()
	var stance := motive()
	if stance.is_empty():
		return {"outcome": "choose", "choose_scar": true,
			"title": "How do you step through?",
			"body": "The tear leads where they went — "
				+ "the ones who did this. The road is "
				+ "the same either way. What you carry "
				+ "through it is not. Choose once; the "
				+ "scar will remember."}
	if stance == "revenge":
		if not discovered():
			return _sealed_act("Stepping through")
		state["departed"] = true
		return {"outcome": "pursue",
			"title": "After Them",
			"body": "No recipe, no growing. You step "
				+ "through the scar as you are, in "
				+ "pursuit — and your companions stay "
				+ "home, out of this. The way stands "
				+ "open behind you."}
	if not bool(state["finaleScarPaid"]):
		var short: Array[String] = []
		for item_id: String in SCAR_PRICE.keys():
			var count := int(SCAR_PRICE[item_id])
			if not inventory.has(item_id, count):
				short.append(_item_name(item_id) + " ×"
					+ str(count) + " (have "
					+ str(inventory.count_of(item_id)) + ")")
		if not short.is_empty():
			return {"outcome": "wait",
				"title": "The Price of Reading",
				"body": "To read the tear and grow your "
					+ "own way, passage protections: "
					+ _cost_text(SCAR_PRICE)
					+ ". Still short: "
					+ ", ".join(short) + "."}
		for item_id: String in SCAR_PRICE.keys():
			inventory.deduct(item_id, int(SCAR_PRICE[item_id]))
		state["finaleScarPaid"] = true
		return {"outcome": "pay",
			"title": "The Way Is Grown",
			"body": "Scale and saltglass and thread, "
				+ "warded into a way of your own. "
				+ "Address the scar again when you are "
				+ "ready to descend."}
	if not discovered():
		return _sealed_act("Descending")
	state["departed"] = true
	return {"outcome": "descend",
		"title": "Reading the Tear",
		"body": "You read the tear as you pass — the "
			+ "one reading the world has never allowed "
			+ "— and grow through it your own way, "
			+ "alone. Your companions stay home. The "
			+ "way stands open behind you."}
