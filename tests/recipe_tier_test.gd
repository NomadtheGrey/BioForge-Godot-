extends Node
## Driven proof for the recipe-tier raw-supply law
## (Adam, 2026-12-21, Planter Trowel audit): a tier is
## built from a tier-below product, so raw supplies that
## also have a crafted alternate door (basic_compost,
## clean_bone) must not raise the tier of what pays them.
## Run: godot --headless --path . \
##   res://tests/recipe_tier_test.tscn

var _failures: Array[String] = []
var _checks: int = 0


func _check(check_name: String, ok: bool,
		detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", check_name)
	else:
		_failures.append(check_name + " " + detail)
		print("FAIL - ", check_name, " ", detail)


func _ready() -> void:
	var forge := BioForgeForge.new()
	var by_id: Dictionary = {}
	for recipe: Dictionary in BioForgeRecipeData.recipes():
		by_id[String(recipe["id"])] = recipe

	# The reported case: soft_fiber + basic_compost, both
	# raw, so the Planter Module is Tier 1, not Tier 2.
	_check("planter module tier 1",
		forge.access_tier(by_id["craft_planter_module"]) == 1,
		str(forge.access_tier(by_id["craft_planter_module"])))
	# Compost/bone payers generally sit at Tier 1.
	for recipe_id: String in [
			"craft_hand_lantern_fern", "craft_planter",
			"craft_cultivation_mound", "craft_culture_vat",
			"craft_holding_pen", "craft_growth_fertilizer",
			"craft_bio_forge_station", "craft_homestead_helm",
			"craft_bone_chime_sentinel"]:
		_check(recipe_id + " tier 1",
			forge.recipe_tier(by_id[recipe_id]) == 1,
			str(forge.recipe_tier(by_id[recipe_id])))
	# Built from built things still climbs: the radar's
	# four subassemblies are forge-only products.
	_check("prismatic radar tier 2",
		forge.access_tier(
			by_id["craft_prismatic_field_radar"]) == 2)
	_check("prismatic lifefinder tier 2",
		forge.recipe_tier(
			by_id["craft_prismatic_lifefinder"]) == 2)
	# Shield line reads as its copy/pins say: scute 1,
	# lantern (scute + lantern-fern) 2, fenback 3.
	_check("scute shield tier 1",
		forge.access_tier(by_id["craft_scute_shield"]) == 1)
	_check("lantern shield tier 2",
		forge.access_tier(by_id["craft_lantern_shield"]) == 2,
		str(forge.recipe_tier(by_id["craft_lantern_shield"])))
	_check("fenback shield tier 3",
		forge.access_tier(by_id["craft_fenback_shield"]) == 3,
		str(forge.recipe_tier(by_id["craft_fenback_shield"])))
	# Consume-upgrade chains still climb past tier 2.
	_check("glass sting tier 3",
		forge.recipe_tier(by_id["craft_glass_sting"]) == 3)
	_check("storm lance tier 3",
		forge.recipe_tier(by_id["craft_storm_lance"]) == 3)
	# The trowel itself crafts at a station from raw stock
	# in hand — no tier lock stands in the way.
	var inventory := BioForgeInventory.new()
	inventory.add("soft_fiber", 2)
	inventory.add("basic_compost", 1)
	_check("planter module craftable at forge",
		forge.can_craft(by_id["craft_planter_module"],
			inventory, true),
		forge.block_reason(by_id["craft_planter_module"],
			inventory, true))

	print("recipe_tier_test: %d/%d" % [
		_checks - _failures.size(), _checks])
	get_tree().quit(0 if _failures.is_empty() else 1)
