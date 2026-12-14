class_name BioForgeHandOffice
extends RefCounted
## THE PLAYER'S HAND — the attract/repel dial
## (one-law-of-life.md, AMENDMENT — Adam's ruling
## 2026-10-20; built 2026-12-14 after the pens, as
## slotted). Adam's words: "We'll have a way for the
## player to attract creatures to a zone, or repel
## them as desired. That handles the situation where
## a player wants extinction, or wants to create a
## zoo."
##
## The shape, per the doc: TWO single-purpose
## growables (the creatures chair's lean, taken —
## grown things here are single-purpose, and the
## placement refusal teaches better than a mode
## switch). A Calling Bloom planted in a zone sets
## that zone's dial to CALLING; a Bitterthorn Ward
## sets it to WARDED; neither standing is neutral.
## One dial per zone: attract and repel never coexist
## (placement refuses the second while the first
## stands — the refusal teaches). Removing the
## structure un-dials the zone.
##
## NO NEW SAVE STATE: the resolver reads the dial
## from the zone's own player structures, which
## already ride every parked snapshot and save
## record. This office is the dial's one home —
## one_law.gd asks here, base_office places here,
## main reads the banner line here.
##
## What CALLING does (doc numbers, DRAFT): receiver
## lines rise (first arrival below 90% of census,
## second below 70%), absence steps shorten
## (10 min / 8 h), the birth health line drops
## (80% -> 65%) and its step shortens, and a calling
## donor HOLDS its own (floor 50% -> 75%). What it
## NEVER does: lift the census ceiling, widen the
## intersection, resurrect a saga-removed species,
## or drain a neighbor below its floor. Calling
## raises lines, never ceiling or intersection.
##
## What WARDED does: the zone refuses life — no
## wandering in, no births, no far country (the
## player's standing NO bars even the last road;
## lift the ward and the law resumes). Residents
## LEAVE: up to 2 per absence step walk out to
## adjacent zones that will have them (the
## receiver's intersection, ceiling, and saga
## removals govern; nowhere legal to go = stays).
## Scope boundary: zone-wide and species-blind.
## Per-species extinction stays the saga system's
## office — the ward never becomes a pocket saga.
##
## Open point from the doc, resolved at build and
## named: neighbor-pulled wandering out of a warded
## zone eases too — a warded donor's floor is waived
## for pulls as well as for its own emigration pass
## (the ward wants them gone either way; the
## never-give-the-last-of-a-species rule still
## holds, so a pull cannot finish a species there —
## only the ward's own emigration, species-blind,
## can empty the last chair). DRAFT for the pin
## pass, like every number here.
##
## The dial is taught (no sneaky features): item
## copy, forge entry, placement preview + refusal,
## this panel, and a line in the zone label. The
## arrivals themselves stay unannounced weather.

const CALLING_TYPE := "calling_bloom"
const WARDED_TYPE := "bitterthorn_ward"
const DIAL_TYPES: Array[String] = [CALLING_TYPE, WARDED_TYPE]

# DRAFT numbers for Adam's pin pass (doc-proposed
# where the doc proposed).
const CALLING_FIRST_LINE := 0.9 # proposed (was 0.6)
const CALLING_SECOND_LINE := 0.7 # proposed (was 0.4)
const CALLING_FIRST_STEP_MS := 10 * 60_000 # proposed
const CALLING_SECOND_STEP_MS := 8 * 3_600_000 # proposed
const CALLING_HEALTH_LINE := 0.65 # proposed (was 0.8)
# Doc: birth step "shortens", no number — half, DRAFT.
const CALLING_BIRTH_STEP_MS := 24 * 3_600_000 # DRAFT
const CALLING_BIRTH_STEP_SEASON_MS := 12 * 3_600_000 # DRAFT
const CALLING_DONOR_FLOOR := 0.75 # proposed (was 0.5)
const EMIGRANTS_PER_STEP := 2 # doc: up to 2 per step
# Steps counted on the wandering clock (30 min);
# the cap keeps a month away from emptying a zone
# in one resolution — the ward empties at the
# speed the country allows. DRAFT.
const EMIGRATION_MAX_STEPS := 4 # DRAFT


## The dial a structure list sets: "calling",
## "warded", or "" (neutral). First dial found
## wins — placement law guarantees at most one.
static func dial_of(structures: Array) -> String:
	for structure: Dictionary in structures:
		var type := String(structure.get("type", ""))
		if type == CALLING_TYPE:
			return "calling"
		if type == WARDED_TYPE:
			return "warded"
	return ""


static func is_dial_type(type: String) -> bool:
	return type in DIAL_TYPES


## The zone-label line: the dial's state is readable
## on arrival, the way pen surfaces teach the pen.
static func banner_line(dial: String) -> String:
	var lines := {
		"calling": "The country here is called",
		"warded": "The country here is warded",
	}
	return String(lines.get(dial, ""))


## Placement preview teaching (builder label).
static func preview_text(type: String) -> String:
	var lines := {
		CALLING_TYPE: "this zone will be called — wild "
			+ "life returns fuller and quicker, up to "
			+ "what the land was dealt, never beyond",
		WARDED_TYPE: "this zone will be warded — no wild "
			+ "life arrives or is born here, and "
			+ "residents walk out as the country allows",
	}
	return String(lines.get(type, ""))


## The refusal when a second dial is aimed at a zone
## that already has one. The refusal teaches.
static func conflict_refusal(
	type: String, standing_type: String
) -> Dictionary:
	var standing_name := String(BioForgeItemData
		.def_of(standing_type).get("name", standing_type))
	var wanted_name := String(BioForgeItemData
		.def_of(type).get("name", type))
	if type == standing_type:
		return {
			"ok": false,
			"title": "One Dial Per Zone",
			"body": "A " + standing_name + " already "
				+ "stands in this zone, and one is the "
				+ "whole of it — the country hears one "
				+ "hand at a time. Dissolve it with the "
				+ "Solvent Sprayer [4] to move it.",
		}
	return {
		"ok": false,
		"title": "Attract and Repel Never Coexist",
		"body": "A " + standing_name + " already sets "
			+ "this zone's dial, so a " + wanted_name
			+ " cannot stand here too — the country "
			+ "cannot be called and warded in the same "
			+ "breath. Dissolve the " + standing_name
			+ " first, and the zone is yours to re-dial.",
	}


## The placed-structure teaching body.
static func placed_body(type: String) -> String:
	var bodies := {
		CALLING_TYPE: "The Calling Bloom opens, breathing "
			+ "scent on the wind. This zone is called: "
			+ "wanderers arrive sooner and fuller, young "
			+ "are born to a thinner country, and its own "
			+ "animals wander out reluctantly. It never "
			+ "calls what this land was not dealt, and "
			+ "never past the census the land can hold — "
			+ "the collection beyond that is the pens' "
			+ "office. Dissolve it and the calling ends.",
		WARDED_TYPE: "The Bitterthorn Ward takes root, "
			+ "bitter on every wind. This zone is warded: "
			+ "nothing wanders in, nothing is born wild "
			+ "here, and even the far country's last road "
			+ "is barred while it stands. Residents walk "
			+ "out to country that will have them, a few "
			+ "at a time — an animal with nowhere legal "
			+ "to go stays. The ward is zone-wide and "
			+ "species-blind; it is not a saga. Dissolve "
			+ "it and the law resumes.",
	}
	return String(bodies.get(type, ""))


## Panel view (hud/base_panel.gd renders it): what
## the dial does, what it never does, and the
## zone's standing count against its census — the
## arithmetic the player is steering.
static func panel_view(target: Dictionary) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var type := String(structure["type"])
	var record: Dictionary = target["record"]
	var census: Dictionary = record.get("census", {})
	var total := BioForgeOneLaw.census_total(census)
	var wild := 0
	for entity: Dictionary in record["data"].get("fauna", []):
		if not bool(entity.get("is_tamed", false)):
			wild += 1
	var name := String(BioForgeItemData.def_of(type)
		.get("name", type))
	var faces := {
		CALLING_TYPE: {
			"subtitle": "This zone is called. The wild "
				+ "country around it runs fuller and "
				+ "quicker — the zoo's wild side.",
			"does": [
				"Wanderers arrive below 90% of census "
					+ "(second below 70%), on shorter "
					+ "absences (10 min / 8 h).",
				"Young are born once the country holds "
					+ "65% of census, on a shorter step.",
				"Its own animals wander out reluctantly "
					+ "(donor floor 75%).",
			],
			"never": [
				"Never lifts the census ceiling — wild "
					+ "life caps at what the land was "
					+ "dealt. Beyond that is the pens.",
				"Never widens the intersection — no "
					+ "summoning fen country into ember "
					+ "country.",
				"Never resurrects a saga-removed "
					+ "species, never drains a neighbor "
					+ "below its floor.",
			],
		},
		WARDED_TYPE: {
			"subtitle": "This zone is warded. It refuses "
				+ "wild life, and its residents leave "
				+ "as the country allows.",
			"does": [
				"No wandering in, no wild births, no "
					+ "far country — the standing NO "
					+ "bars even the last road.",
				"Up to 2 residents per absence step "
					+ "walk out to adjacent country that "
					+ "will have them.",
				"An animal with nowhere legal to go "
					+ "stays. The ward empties a zone at "
					+ "the speed the country allows.",
			],
			"never": [
				"Never per-species — zone-wide and "
					+ "species-blind. Extinction of a "
					+ "kind is the saga's office, not a "
					+ "player's afternoon.",
				"Never touches kept animals: tamed "
					+ "companions and penned stock are "
					+ "yours, ward or no ward.",
				"Never permanent: dissolve the ward "
					+ "and the law resumes.",
			],
		},
	}
	var face: Dictionary = faces.get(type, {})
	var sections: Array = []
	var count_lines: Array = [{
		"text": "Wild residents " + str(wild) + " of "
			+ str(total) + " census — the ceiling "
			+ "calling cannot lift and the ward "
			+ "empties toward zero.",
		"action": "", "item_id": "", "disabled": true,
	}]
	sections.append({
		"heading": "The country as it stands",
		"lines": count_lines,
	})
	var does_lines: Array = []
	for line: String in face.get("does", []):
		does_lines.append({
			"text": line, "action": "", "item_id": "",
			"disabled": true,
		})
	sections.append({
		"heading": "What the dial does",
		"lines": does_lines,
	})
	var never_lines: Array = []
	for line: String in face.get("never", []):
		never_lines.append({
			"text": line, "action": "", "item_id": "",
			"disabled": true,
		})
	sections.append({
		"heading": "What it never does",
		"lines": never_lines,
	})
	return {
		"title": name,
		"subtitle": String(face.get("subtitle", "")),
		"sections": sections,
		"actions": [],
		"footer": "One dial per zone. Dissolve it with "
			+ "the Solvent Sprayer [4] and the zone "
			+ "returns to neutral country.",
	}
