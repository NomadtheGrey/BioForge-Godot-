class_name BioForgeEquipment
extends RefCounted
## Equipment ladders + Left Hand + striker — slice 8
## batch 4.
##
## Provenance: web src/game/creatures/shields.ts (shield
## family, Left Hand cycle, bite resolution, lodestone
## pull), helmet.ts (helm platform, visors, read tiers),
## quicksteps.ts (Windlung, water module), weapons.ts
## (six strikers), hooks/useShieldWield.ts (raise, guard
## break, spore cooldown), App.tsx (hand fills itself,
## cycle transfer, craft stow), useGameLoop.ts (braced
## slow/drain, water stance, spore tax, ember soles).
## Numbers and words verbatim where the web states them.
##
## THE DOCTRINE (Adam): gauntlet ACT / helmet KNOW /
## Quicksteps MOVE / shield WARD. Per-piece state lives
## in the piece: a shield's graft + lodestone slots are
## its own growth record (moved here from the forge,
## batch 2's seam); the Left Hand's held piece is state;
## everything else is OWNERSHIP-DERIVED — modules ride
## their platform by being owned, rungs accumulate,
## consume-upward ladders leave one rung standing, and
## there is no equip screen and no stat clothing. "There
## is no best shield": the ladder consumes upward, so
## the hand takes THE shield, never a ranked best.
##
## Save-ready optional fields: held piece, shield
## growth, striker draw. Raise/stance/cooldowns are
## runtime postures, never saved (web law).

# --- Shield family (shields.ts SHIELDS) ----------------
## [item_id, tier, has_lamp]. The Bulwark is abolished;
## its pull is the lodestone slot below.
const SHIELDS: Array = [
	["scute_shield", 1, false],
	["lantern_shield", 2, true],
	["fenback_shield", 3, true],
]
const SHIELD_FRONTAL_ARC_DEG := 120.0
const SHIELD_PASSIVE_BLUNT := 0.5
const SHIELD_STAMINA_PER_BLOCK := 8.0
const SHIELD_RAISED_DRAIN_PER_SEC := 3.0
const SHIELD_GUARD_BREAK_SECONDS := 1.5
const SHIELD_BRACED_SLOW := 0.55
const SHIELD_BRACED_STAGGER_SECONDS := 0.4
const GRAFT_REFLECT_PASSIVE := 4.0
const GRAFT_REFLECT_BRACED := 10.0
const GRAFT_NAME := "Thorn Spikes"
const LODESTONE_NAME := "Lodestone"
const SPORE_RADIUS := 3.5
const SPORE_COOLDOWN_SECONDS := 6.0
const SPORE_STAGGER_SECONDS := 1.2
const SPORE_KNOCKBACK_METERS := 2.5
const LEE_DISTANCE := 2.2
const LEE_HALF_ANGLE_DEG := 40.0
## Drop pull (shields.ts DROP_MAGNET_*): base, lodestone
## worn, lodestone braced. Pickup radius never changes.
const DROP_MAGNET_BASE := {"radius": 5.0, "speed": 3.5}
const DROP_MAGNET_CARRIED := {"radius": 9.0, "speed": 4.5}
const DROP_MAGNET_BRACED := {"radius": 13.0, "speed": 5.5}

## Left Hand cycle order (shields.ts LEFT_HAND_CYCLE):
## the lantern, then the shield ladder. Owned only, no
## stow stop — the hand is never emptied by walking it.
const LEFT_HAND_CYCLE: Array[String] = [
	"hand_lantern_fern", "scute_shield",
	"lantern_shield", "fenback_shield",
]
const LANTERN_ITEM := "hand_lantern_fern"
## Held light (threeEngine setHeldLight): generous cyan,
## braced lamp-shield throws it forward, longer reach.
## Energies are web pool intensities; main re-bases them
## to Godot omni energy DRAFT (units differ).
const LANTERN_COLOR := Color(0.404, 0.910, 0.976) # 0x67e8f9
const LANTERN_RANGE := 38.0
const LANTERN_INTENSITY := 90.0
const LANTERN_BRACED_RANGE := 46.0
const LANTERN_BRACED_INTENSITY := 120.0
const LANTERN_BRACED_THROW := 2.5
const LANTERN_HEIGHT := 1.6
## Focused beam riding the same lamp (Adam 2026-12-23:
## "It could do both" — lantern glow for travelling,
## a focused beam for searching, not far fetched).
## The pooled omni above stays the glow, numbers
## untouched; the beam is a SpotLight3D aimed where
## the bearer looks (player/lantern_beam.gd). At rest
## it is broad and soft; braced — the guard already
## throws the glow forward — it tightens, lengthens
## and brightens, the searching shape. Godot spot
## units (energy multiplier, range m, half-angle deg),
## DRAFT until Adam's laptop eye.
const LANTERN_BEAM := {
	"range": 42.0, "angle": 24.0, "energy": 8.0,
}
const LANTERN_BEAM_BRACED := {
	"range": 60.0, "angle": 15.0, "energy": 14.0,
}
## Biolume brow-glow (threeEngine): far weaker than the
## lantern, dark country only (dayness < 0.25 / instance).
const VISOR_GLOW_COLOR := Color(0.561, 0.961, 0.824) # 0x8ff5d2
const VISOR_GLOW_RANGE := 13.0
const VISOR_GLOW_INTENSITY := 10.0
const VISOR_DARK_DAYNESS := 0.25

# --- Helmet KNOW (helmet.ts) --------------------------
const HELM_ITEM := "homestead_helm"
const HELMET_MODULES: Array[String] = [
	"prismatic_field_radar", "prismatic_lifefinder",
	"trail_lens", "spore_filter", "biolume_visor",
	"shade_visor", "identifier_lens", "glyph_lens",
	"charge_sight",
]

# --- Quicksteps MOVE (quicksteps.ts) ------------------
const QUICKSTEPS_ITEM := "quicksteps"
const BOOTS_GROWTHS: Array[String] = [
	"waders", "webfoots", "stillsteps", "ember_soles",
	"windlung_sprig", "windlung_bellows", "windlung_heart",
]
const WINDLUNG_RUNGS: Array[String] = [
	"windlung_sprig", "windlung_bellows", "windlung_heart",
]
## [drain, regen] by tier 0-3 (WINDLUNG_FACTORS).
const WINDLUNG_FACTORS: Array = [
	[1.0, 1.0], [0.7, 1.8], [0.45, 2.8], [0.18, 4.5],
]
## Variant-country taxes the growths answer (useGameLoop):
## Mirror Marsh drag, Fungal Hollow spore tax.
const MARSH_DRAG := 0.85
const SPORE_TAX_PER_SEC := 8.0

# --- Strikers (weapons.ts WEAPONS) --------------------
## [item_id, kind, tier, damage, cooldown_s, stamina,
##  reach_or_speed, flinch_or_burst]. Close rows carry
## reach + flinch; ranged rows projectile speed + burst
## radius (0 = single-target). One weapon per tier per
## kind; tier crafts consume the rung below.
const WEAPONS: Array = [
	["briar_barb", "close", 1, 18.0, 0.45, 8.0, 2.4, 0.35],
	["spit_pod", "ranged", 1, 12.0, 0.9, 6.0, 16.0, 0.0],
	["chitin_fang", "close", 2, 34.0, 0.5, 9.0, 2.4, 0.4],
	["spore_puffer", "ranged", 2, 24.0, 1.1, 8.0, 15.0, 1.8],
	["glass_sting", "close", 3, 55.0, 0.55, 10.0, 2.5, 0.45],
	["storm_lance", "ranged", 3, 44.0, 1.3, 10.0, 26.0, 0.0],
]
const STRIKER_REACH_GRACE := 0.6
const STRIKER_RANGED_MAX := 42.0
const STRIKER_AIM_TOLERANCE := 2.0

## Per-piece state (save-ready).
var held_item_id := ""
var shield_growth: Dictionary = {}
var striker_draw := "close"
## Runtime postures (never saved, web law).
var raised := false
## Opens on walk, so the held step greets a new tier-2
## owner first (web waterModeRef).
var water_walk := true
var _clock := 0.0
var _guard_broken_until := 0.0
var _spore_ready_at := 0.0
var _last_strike_at := -100.0


# --- Shield table reads -------------------------------

static func shield_def(item_id: String) -> Dictionary:
	for row: Array in SHIELDS:
		if String(row[0]) == item_id:
			return {
				"item_id": item_id, "tier": int(row[1]),
				"has_lamp": bool(row[2]),
			}
	return {}


static func is_shield_item(item_id: String) -> bool:
	return not shield_def(item_id).is_empty()


func held_shield() -> Dictionary:
	return shield_def(held_item_id)


## The held light burns only from the Left Hand: the
## lantern itself, or a lamp grown into the held shield.
## A pouched lantern lights nothing (Adam's rule).
func lamp_lit() -> bool:
	if held_item_id == LANTERN_ITEM:
		return true
	var shield := held_shield()
	return not shield.is_empty() and bool(shield["has_lamp"])


func graft_of(shield_id: String) -> String:
	var record: Dictionary = shield_growth.get(shield_id, {})
	return String(record.get("graft", ""))


func lodestone_of(shield_id: String) -> bool:
	var record: Dictionary = shield_growth.get(shield_id, {})
	return bool(record.get("lodestone", false))


## Stamp the graft slot (web graftShield): one graft per
## shield, the lodestone sibling survives. Returns the
## notification {title, body} or {} when refused.
func stamp_graft(shield_id: String) -> Dictionary:
	if not graft_of(shield_id).is_empty():
		return {}
	_growth_record(shield_id)["graft"] = "spikes"
	return {
		"title": GRAFT_NAME + " Grafted",
		"body": GRAFT_NAME + " take hold across the shield's "
			+ "face — strikes that land on it will answer.",
	}


## Set the lodestone slot (web setLodestone): refuses a
## second stone while one stands.
func stamp_lodestone(shield_id: String) -> Dictionary:
	if lodestone_of(shield_id):
		return {}
	_growth_record(shield_id)["lodestone"] = true
	var shield_name := String(BioForgeItemData.def_of(shield_id)
		.get("name", "shield"))
	return {
		"title": "Lodestone Set",
		"body": "The lodestone takes hold in the " + shield_name
			+ " — dropped things will drift to you while it "
			+ "is worn.",
	}


func _growth_record(shield_id: String) -> Dictionary:
	if not shield_growth.has(shield_id):
		shield_growth[shield_id] = {}
	return shield_growth[shield_id]


## Consume-upgrade inheritance (web graftInheritanceOnCraft
## + forge stamp tail): a shield grown from a shield
## keeps its graft kind and lodestone. Set recipes stamp
## their own and never inherit.
func inherit_growth(recipe: Dictionary) -> void:
	if not String(recipe.get("graft_shield", "")).is_empty():
		stamp_graft(String(recipe["graft_shield"]))
		return
	if not String(recipe.get("lodestone_shield", "")).is_empty():
		stamp_lodestone(String(recipe["lodestone_shield"]))
		return
	var output_id := String(recipe["output_id"])
	if not is_shield_item(output_id):
		return
	for slot: Array in recipe["ingredients"]:
		var ingredient_id := String(slot[0])
		if ingredient_id == output_id:
			continue
		if not is_shield_item(ingredient_id):
			continue
		var kind := graft_of(ingredient_id)
		var lodestone := lodestone_of(ingredient_id)
		if kind.is_empty() and not lodestone:
			continue
		if not kind.is_empty():
			_growth_record(output_id)["graft"] = kind
		if lodestone:
			_growth_record(output_id)["lodestone"] = true
		return


## The drop pull for the shield in hand right now
## (shields.ts dropMagnetFor).
func drop_magnet() -> Dictionary:
	var shield := held_shield()
	if shield.is_empty() \
			or not lodestone_of(String(shield["item_id"])):
		return DROP_MAGNET_BASE.duplicate()
	if raised:
		return DROP_MAGNET_BRACED.duplicate()
	return DROP_MAGNET_CARRIED.duplicate()


# --- Left Hand law ------------------------------------

## Owned cycle order: held counts as owned (it is out of
## the pouch), the rest read the pouch.
func left_hand_order(inventory: BioForgeInventory) -> Array[String]:
	var out: Array[String] = []
	for item_id: String in LEFT_HAND_CYCLE:
		if item_id == held_item_id or inventory.has(item_id):
			out.append(item_id)
	return out


## The piece an empty hand takes (shields.ts
## leftHandPiece): THE shield — last owned rung for
## determinism, at most one stands in play — else the
## lantern, else nothing.
func left_hand_piece(inventory: BioForgeInventory) -> String:
	var shield := ""
	for row: Array in SHIELDS:
		if inventory.has(String(row[0])):
			shield = String(row[0])
	if not shield.is_empty():
		return shield
	if inventory.has(LANTERN_ITEM):
		return LANTERN_ITEM
	return ""


## THE HAND FILLS ITSELF (Adam, 2026-10-17): whenever
## the hand stands empty and a piece is owned, it takes
## it — raising deducts from the pouch, the standing
## transfer model. A held piece stands untouched: the
## player's choice is honored while it holds. Returns
## true when the hand changed. (Mid-carry the kit is
## inert and the fill waits — carry rides batch 5; the
## seam is main's to gate when carrying exists.)
func auto_fill(inventory: BioForgeInventory) -> bool:
	if LEFT_HAND_CYCLE.has(held_item_id):
		return false
	var best := left_hand_piece(inventory)
	if best.is_empty():
		if held_item_id.is_empty():
			return false
		held_item_id = ""
		raised = false
		return true
	inventory.deduct(best, 1)
	held_item_id = best
	return true


## Walk the cycle (App cycleLeftHand): owned pieces
## only, wraps at both ends, NO stow stop. The old
## piece returns to the pouch, the new one leaves it.
## Returns the notification {title, body}; empty hand
## and empty pouch refuses in the web's words.
func cycle_left_hand(
	inventory: BioForgeInventory, direction: int
) -> Dictionary:
	var owned := left_hand_order(inventory)
	if owned.is_empty():
		return {
			"title": "Empty Left Hand",
			"body": "Craft a Hand Lantern-Fern at the "
				+ "Bio-Forge [B] to hold something here.",
		}
	var index := owned.find(held_item_id)
	var next := ""
	if index < 0:
		next = owned[0]
		if direction < 0:
			next = owned[owned.size() - 1]
	if index >= 0:
		next = owned[wrapi(index + direction, 0, owned.size())]
	if next == held_item_id:
		# One piece owned: the cycle is a choice of one.
		return {}
	if not held_item_id.is_empty():
		inventory.add(held_item_id, 1)
	inventory.deduct(next, 1)
	held_item_id = next
	if held_shield().is_empty():
		raised = false
	var item_name := String(BioForgeItemData.def_of(next)
		.get("name", next))
	if next == LANTERN_ITEM:
		return {
			"title": "Lantern Raised",
			"body": "The Hand Lantern-Fern takes your left "
				+ "hand — its light goes where you go.",
		}
	return {
		"title": item_name + " Raised",
		"body": "The " + item_name + " takes your left hand "
			+ "— strikes from its front will break on it.",
	}


## Craft stow (App handleCraftRecipe): a held ingredient
## is invisible to the pouch check, so the hand stows
## FIRST and the craft reads the whole pouch. The hand
## refills itself after (auto_fill).
func stow_for_craft(
	recipe: Dictionary, inventory: BioForgeInventory
) -> bool:
	if held_item_id.is_empty():
		return false
	for slot: Array in recipe["ingredients"]:
		if String(slot[0]) == held_item_id:
			inventory.add(held_item_id, 1)
			held_item_id = ""
			raised = false
			return true
	return false


# --- Shield wield state (useShieldWield) --------------

## The raise, refused unless a shield is held and the
## guard is up. Lowering is always allowed. (Carry
## refusal rides batch 5 with the vault haul.)
func set_raised(want: bool) -> void:
	if not want:
		raised = false
		return
	if held_shield().is_empty():
		return
	if _clock < _guard_broken_until:
		return
	raised = true


func guard_broken() -> bool:
	return _clock < _guard_broken_until


func spore_ready() -> bool:
	return _clock >= _spore_ready_at


## Guard break: the shield drops, a vulnerable beat runs.
## Returns the notification (web breakGuard words).
func break_guard() -> Dictionary:
	raised = false
	_guard_broken_until = _clock + SHIELD_GUARD_BREAK_SECONDS
	return {
		"title": "Guard Broken",
		"body": "The blows beat your guard down — the shield "
			+ "drops for a breath. Back off or brace for it.",
	}


func tick(delta: float) -> void:
	_clock += delta
	if held_shield().is_empty():
		raised = false


## Rooted Stance: braced Fenback, nothing displaces the
## bearer (branch-keyed, never tier-keyed).
func displacement_immune() -> bool:
	return held_item_id == "fenback_shield" and raised


# --- Bite resolution (shields.ts, pure) ---------------
## The bite site itself is modes-gated (hunt harm rides
## the difficulty batch); the resolver stands complete
## and test-pinned so the seam is one call when bites
## arm. Reflect/burst counter-hits queue as side effects
## exactly as web queues them.

static func angle_difference(a: float, b: float) -> float:
	var d := fposmod(a - b, TAU)
	if d > PI:
		d -= TAU
	return d


static func in_arc(
	attacker_angle: float, facing: float, arc_deg: float
) -> bool:
	return absf(angle_difference(attacker_angle, facing)) \
		<= arc_deg * PI / 360.0


## {kind: none|passive|braced, final_damage}. The
## Fenback's wrap: passive blunt extends to the rear,
## the braced wall does not widen.
static func resolve_bite(
	damage: float, attacker_angle: float, facing: float,
	shield_id: String, is_raised: bool, is_guard_broken: bool
) -> Dictionary:
	if shield_id.is_empty() or is_guard_broken:
		return {"kind": "none", "final_damage": damage}
	var frontal := in_arc(
		attacker_angle, facing, SHIELD_FRONTAL_ARC_DEG)
	var rear := not frontal \
		and shield_id == "fenback_shield" \
		and in_arc(attacker_angle, facing + PI,
			SHIELD_FRONTAL_ARC_DEG)
	if is_raised:
		if frontal:
			return {"kind": "braced", "final_damage": 0.0}
		return {"kind": "none", "final_damage": damage}
	if frontal or rear:
		return {
			"kind": "passive",
			"final_damage": roundf(damage * SHIELD_PASSIVE_BLUNT),
		}
	return {"kind": "none", "final_damage": damage}


## One incoming strike through the held shield (web
## resolveShieldStrike): braced blocks pay stamina or
## the guard breaks and the strike lands full; graft
## reflect and the Spore Answer queue as side effects.
## pay_stamina: (amount) -> bool, main's payer.
func resolve_strike(
	damage: float, attacker_angle: float, facing: float,
	attacker_id: String, pay_stamina: Callable
) -> Dictionary:
	var shield := held_shield()
	if shield.is_empty():
		return {"final_damage": damage, "effects": []}
	var outcome := resolve_bite(
		damage, attacker_angle, facing, held_item_id,
		raised, guard_broken())
	var kind := String(outcome["kind"])
	var graft := graft_of(held_item_id)
	if kind == "braced":
		if not bool(pay_stamina.call(SHIELD_STAMINA_PER_BLOCK)):
			var note := break_guard()
			return {
				"final_damage": damage, "effects": [],
				"guard_broken": note,
			}
		var reflect := 0.0
		if not graft.is_empty():
			reflect = GRAFT_REFLECT_BRACED
		var effects: Array = [{
			"kind": "hit", "target_id": attacker_id,
			"damage": reflect,
			"flinch": SHIELD_BRACED_STAGGER_SECONDS,
		}]
		if held_item_id == "fenback_shield" and spore_ready():
			_spore_ready_at = _clock + SPORE_COOLDOWN_SECONDS
			effects.append({
				"kind": "burst",
				"grafted": graft == "spikes",
			})
		return {"final_damage": 0.0, "effects": effects}
	if kind == "passive" and not graft.is_empty():
		return {
			"final_damage": float(outcome["final_damage"]),
			"effects": [{
				"kind": "hit", "target_id": attacker_id,
				"damage": GRAFT_REFLECT_PASSIVE, "flinch": 0.0,
			}],
		}
	return {
		"final_damage": float(outcome["final_damage"]),
		"effects": [],
	}


## Shared Cover lee test (shields.ts allyInLeeZone):
## complete and waiting for multi-target bites.
static func ally_in_lee(
	bearer: Vector2, bearer_facing: float, ally: Vector2
) -> bool:
	var delta := ally - bearer
	if delta.length() > LEE_DISTANCE:
		return false
	var ally_bearing := atan2(delta.x, delta.y)
	return absf(angle_difference(
		ally_bearing, bearer_facing + PI)) \
		<= LEE_HALF_ANGLE_DEG * PI / 180.0


# --- Helmet KNOW derivations (helmet.ts) --------------
## Ownership is installation; a module without its helm
## is glass, not sight — every read is helm AND module.

func helm_worn(inventory: BioForgeInventory) -> bool:
	return inventory.has(HELM_ITEM)


func module_worn(
	inventory: BioForgeInventory, module_id: String
) -> bool:
	return helm_worn(inventory) and inventory.has(module_id)


func biolume_visor_worn(inventory: BioForgeInventory) -> bool:
	return module_worn(inventory, "biolume_visor")


func spore_filter_worn(inventory: BioForgeInventory) -> bool:
	return module_worn(inventory, "spore_filter")


func shade_visor_worn(inventory: BioForgeInventory) -> bool:
	return module_worn(inventory, "shade_visor")


func glyph_lens_worn(inventory: BioForgeInventory) -> bool:
	return module_worn(inventory, "glyph_lens")


func charge_sight_worn(inventory: BioForgeInventory) -> bool:
	return module_worn(inventory, "charge_sight")


## Zone read tier: 0 unidentified, 1 Trail Lens names
## the family, 2 Identifier Lens names it all.
func read_tier(inventory: BioForgeInventory) -> int:
	if module_worn(inventory, "identifier_lens"):
		return 2
	if module_worn(inventory, "trail_lens"):
		return 1
	return 0


## Radar tier (App taxonomy): helm + Field Radar is
## wayfinding (1), the Lifefinder growth adds creature
## location (2). The minimap panel itself is HUD parity
## still to come; the derivation + ping list stand here.
func radar_tier(inventory: BioForgeInventory) -> int:
	if not helm_worn(inventory):
		return 0
	if not inventory.has("prismatic_field_radar"):
		return 0
	if inventory.has("prismatic_lifefinder"):
		return 2
	return 1


# --- Quicksteps MOVE derivations (quicksteps.ts) ------

func windlung_tier(inventory: BioForgeInventory) -> int:
	for tier in range(WINDLUNG_RUNGS.size(), 0, -1):
		if inventory.has(WINDLUNG_RUNGS[tier - 1]):
			return tier
	return 0


## [drain, regen] factors for the worn rung.
func stamina_factors(inventory: BioForgeInventory) -> Array:
	return WINDLUNG_FACTORS[windlung_tier(inventory)]


func ember_soles_grown(inventory: BioForgeInventory) -> bool:
	return inventory.has("ember_soles")


func waders_grown(inventory: BioForgeInventory) -> bool:
	return inventory.has("waders")


## Water module tier: 1 webfoots stroke, 2 stillsteps
## held step (tier 1 implied; stillsteps alone reads 2).
func water_module_tier(inventory: BioForgeInventory) -> int:
	if inventory.has("stillsteps"):
		return 2
	if inventory.has("webfoots"):
		return 1
	return 0


## F flips the stance (web onWaterStanceToggle): only
## tier 2 carries a choice. Returns the hint words or
## "" when no choice exists.
func toggle_water_stance(inventory: BioForgeInventory) -> String:
	if water_module_tier(inventory) < 2:
		return ""
	water_walk = not water_walk
	if water_walk:
		return "[F] Swim instead"
	return "[F] Walk the water"


# --- Striker derivations (weapons.ts) -----------------

static func weapon_def(item_id: String) -> Dictionary:
	for row: Array in WEAPONS:
		if String(row[0]) == item_id:
			return {
				"item_id": item_id, "kind": String(row[1]),
				"tier": int(row[2]), "damage": float(row[3]),
				"cooldown": float(row[4]),
				"stamina": float(row[5]),
				"reach_or_speed": float(row[6]),
				"flinch_or_burst": float(row[7]),
			}
	return {}


## Best owned striker of a kind: highest tier wins.
func best_weapon(
	inventory: BioForgeInventory, kind: String
) -> Dictionary:
	var best: Dictionary = {}
	for row: Array in WEAPONS:
		if String(row[1]) != kind:
			continue
		if not inventory.has(String(row[0])):
			continue
		if best.is_empty() or int(row[2]) > int(best["tier"]):
			best = weapon_def(String(row[0]))
	return best


## The drawn weapon: best of the drawn kind, the other
## kind if the drawn kind was never grown.
func drawn_weapon(inventory: BioForgeInventory) -> Dictionary:
	var weapon := best_weapon(inventory, striker_draw)
	if not weapon.is_empty():
		return weapon
	var other := "ranged"
	if striker_draw == "ranged":
		other = "close"
	return best_weapon(inventory, other)


## Swap the draw (7 re-tap / wheel, web toggleStrikerDraw).
func toggle_draw() -> void:
	if striker_draw == "close":
		striker_draw = "ranged"
		return
	striker_draw = "close"


## Pace gate (web tryStrikePace): cooldown + stamina,
## paid on whiffs alike; the stamp sets even when
## stamina fails so the winded hear it once per
## cooldown. Returns {ok} or {ok:false, reason}.
## spend_stamina: (amount) -> bool.
func try_strike_pace(
	weapon: Dictionary, spend_stamina: Callable
) -> Dictionary:
	if _clock - _last_strike_at < float(weapon["cooldown"]):
		return {"ok": false, "reason": "cooldown"}
	_last_strike_at = _clock
	if not bool(spend_stamina.call(float(weapon["stamina"]))):
		return {
			"ok": false, "reason": "winded",
			"title": "Too Winded to Strike",
			"body": "Striking takes stamina — catch your breath.",
		}
	return {"ok": true}


## WORN state-word for a pouch line (GearUpgradeCards
## grammar): shield rung WORN / GREW ONWARD, helm
## modules WORN, boots growths ON YOUR SET, gauntlet
## modules GRAFTED. "" for plain cargo.
func state_word(
	item_id: String, inventory: BioForgeInventory
) -> String:
	if is_shield_item(item_id):
		if item_id == held_item_id or inventory.has(item_id):
			return "WORN"
		var top := 0
		for row: Array in SHIELDS:
			if String(row[0]) == held_item_id \
					or inventory.has(String(row[0])):
				top = maxi(top, int(row[1]))
		if int(shield_def(item_id)["tier"]) < top:
			return "GREW ONWARD"
		return ""
	if item_id == HELM_ITEM and inventory.has(item_id):
		return "YOUR HELM"
	if HELMET_MODULES.has(item_id) \
			and module_worn(inventory, item_id):
		return "WORN"
	if item_id == QUICKSTEPS_ITEM and inventory.has(item_id):
		return "YOUR SET"
	if BOOTS_GROWTHS.has(item_id) and inventory.has(item_id):
		return "ON YOUR SET"
	if item_id.begins_with("gauntlet_") \
			and inventory.has(item_id):
		return "GRAFTED"
	if item_id == held_item_id:
		return "IN HAND"
	return ""


## Save-ready state (optional fields; stance/raise are
## postures and stay out, web law).
## Garment failure (Adam 2026-12-21): Earth garments
## already replaced by grown pieces, by need. Optional
## save field; need exposes insufficiency, no timer.
var garments: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"held_item_id": held_item_id,
		"shield_growth": shield_growth.duplicate(true),
		"striker_draw": striker_draw,
		"garments": garments.duplicate(),
	}


func from_dict(state: Dictionary) -> void:
	held_item_id = String(state.get("held_item_id", ""))
	var raw_growth: Variant = state.get("shield_growth", {})
	shield_growth = {}
	if raw_growth is Dictionary:
		shield_growth = raw_growth.duplicate(true)
	striker_draw = String(state.get("striker_draw", "close"))
	if striker_draw != "ranged":
		striker_draw = "close"
	raised = false
	water_walk = true
	garments = {}
	var raw_garments: Variant = state.get("garments", {})
	if raw_garments is Dictionary:
		for key: String in raw_garments.keys():
			garments[key] = bool(raw_garments[key])
