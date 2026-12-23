extends Node
## Driven proof for shed drops on terrain
## (2026-12-22): sample and byproduct sheds land on
## the ground under the creature instead of y = 0,
## instances keep their flat floor, and a standing
## drop's height survives the save round-trip.
## Run: godot --headless --path . \
##   res://tests/shed_drop_test.tscn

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


func _record(instance: bool) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	return {
		"node": node,
		"data": {"instance": instance},
	}


func _creature(local: Vector2, entity: Dictionary,
		interaction: Dictionary) -> Dictionary:
	return {
		"species": "shed_test_critter",
		"local_position": local,
		"entity": entity,
		"interaction": interaction,
	}


func _ready() -> void:
	var seed_value: String = \
		BioForgeWorldGen.DEFAULT_WORLD_SEED
	# Find real sloped country: ground well off the
	# y = 0 datum, so a buried shed cannot pass.
	var slope := Vector2.ZERO
	var slope_y := 0.0
	for gx in range(-40, 41):
		for gz in range(-40, 41):
			var point := Vector2(
				float(gx) * 7.0, float(gz) * 7.0)
			var height: float = BioForgeTerrain.height_at(
				seed_value, point.x, point.y)
			if absf(height) > absf(slope_y):
				slope = point
				slope_y = height
	_check("found country off the datum",
		absf(slope_y) > 1.0, str(slope_y))

	var world := BioForgeWorldView.new()
	add_child(world)
	var office := BioForgeCompanionOffice.new()
	office.world = world

	# Sample shed on the slope.
	var sample_entity: Dictionary = {
		"sample_timer": 99999.0,
		"byproduct_timer": 0.0,
	}
	office.step_sheds(_record(false),
		_creature(slope, sample_entity, {}), 0.0)
	_check("sample shed queued",
		world.pending_drops.size() == 1,
		str(world.pending_drops.size()))
	var sample_drop: Dictionary = world.pending_drops[0]
	var sample_pos: Vector3 = sample_drop["position"]
	_check("sample shed sits on the terrain",
		is_equal_approx(sample_pos.y, slope_y),
		str(sample_pos.y) + " vs " + str(slope_y))
	_check("sample shed is not at the datum",
		absf(sample_pos.y) > 1.0, str(sample_pos.y))
	world.pending_drops.clear()

	# Byproduct shed on the same slope.
	var byproduct_entity: Dictionary = {
		"sample_timer": 0.0,
		"byproduct_timer": 99999.0,
	}
	var interaction: Dictionary = {
		"byproduct_item": "shed_test_byproduct",
		"byproduct_seconds": 60.0,
		"byproduct_tamed_only": false,
	}
	office.step_sheds(_record(false),
		_creature(slope, byproduct_entity, interaction),
		0.0)
	_check("byproduct shed queued",
		world.pending_drops.size() == 1,
		str(world.pending_drops.size()))
	var byproduct_drop: Dictionary = \
		world.pending_drops[0]
	var byproduct_pos: Vector3 = \
		byproduct_drop["position"]
	_check("byproduct shed sits on the terrain",
		is_equal_approx(byproduct_pos.y, slope_y),
		str(byproduct_pos.y) + " vs " + str(slope_y))
	world.pending_drops.clear()

	# Instances keep their flat floor.
	var instance_entity: Dictionary = {
		"sample_timer": 99999.0,
		"byproduct_timer": 0.0,
	}
	office.step_sheds(_record(true),
		_creature(slope, instance_entity, {}), 0.0)
	var instance_drop: Dictionary = \
		world.pending_drops[0]
	var instance_pos: Vector3 = instance_drop["position"]
	_check("instance shed keeps the flat floor",
		instance_pos.y == 0.0, str(instance_pos.y))
	world.pending_drops.clear()

	# Standing drops keep their height through a save.
	var drops := BioForgeDroppedItems.new()
	add_child(drops)
	drops.spawn("shed_test_byproduct", 1,
		Vector3(slope.x, slope_y, slope.y))
	var saved: Dictionary = drops.to_dict()
	var rows: Array = saved["drops"]
	var row: Dictionary = rows[0]
	_check("save carries drop height",
		row.has("y")
		and is_equal_approx(float(row["y"]), slope_y),
		str(row))
	var restored := BioForgeDroppedItems.new()
	add_child(restored)
	restored.from_dict(saved)
	var snapshot: Array = restored.snapshot()
	var restored_row: Dictionary = snapshot[0]
	_check("restored drop keeps its height",
		is_equal_approx(
			float(restored_row["y"]), slope_y),
		str(restored_row))

	# Old saves without a height still load.
	var legacy := BioForgeDroppedItems.new()
	add_child(legacy)
	legacy.from_dict({"drops": [{
		"item_id": "shed_test_byproduct", "count": 1,
		"x": slope.x, "z": slope.y,
	}]})
	_check("legacy save without height loads",
		legacy.drop_count() == 1,
		str(legacy.drop_count()))

	if _failures.is_empty():
		print("SHED DROP ALL PASS ", _checks, "/",
			_checks)
	else:
		print("SHED DROP FAILURES: ", _failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
