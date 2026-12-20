class_name BioForgeTunnel
extends RefCounted
## The BioTunnel (parity fidelity, 2026-12-20) — web
## src/game/world/tunnel.ts pairing law, plus the travel
## verdict the Godot mouths were waiting for.
##
## ONE organism with two mouths: a recipe grows both ends,
## the player sets them down by hand, stepping through
## one delivers you to the other. Pairing is DERIVED,
## never stored as truth: the pair is whole exactly when
## two mouths exist across the loaded zones and every
## visited zone's parked snapshot. Dissolving an end
## needs no bookkeeping — the survivor reads dormant at
## the next count, and a fresh end set down anywhere
## re-pairs the moment it lands. (The structure's
## tunnel.paired stamp from placement is a birth note,
## never read as law.)
##
## Pure functions over mouth refs; the world view gathers
## refs from live records + the parked store and owns
## the teleport validation (clear ground, terrain seat).

const TUNNEL_MAX_MOUTHS := 2
const MOUTH_TYPE := "biotunnel_mouth"


## A mouth ref: {coords:Vector2i, id:String,
## local_position:Vector2, rotation:float,
## player_placed:bool}. Loaded zones speak live; parked
## zones speak through their snapshots; a loaded zone's
## parked copy is stale and never double-counted
## (web findTunnelMouths).
static func find_mouths(
	loaded: Array, parked: Array
) -> Array:
	# loaded: [{coords, structures:[...]}]
	# parked: [{coords, structures:[...]}] (already
	# excluding loaded zones — the store's reader does)
	var out: Array = []
	for zone: Dictionary in loaded:
		for structure: Dictionary in zone["structures"]:
			if String(structure.get("type", "")) == MOUTH_TYPE:
				out.append(_ref(zone["coords"], structure))
	for zone: Dictionary in parked:
		for structure: Dictionary in zone["structures"]:
			if String(structure.get("type", "")) == MOUTH_TYPE:
				out.append(_ref(zone["coords"], structure))
	return out


static func _ref(coords: Vector2i, structure: Dictionary) -> Dictionary:
	var local: Variant = structure.get("local_position", Vector2.ZERO)
	if local is Array and local.size() >= 2:
		local = Vector2(float(local[0]), float(local[1]))
	if not local is Vector2:
		local = Vector2.ZERO
	return {
		"coords": coords,
		"id": String(structure.get("id", "")),
		"local_position": local,
		"rotation": float(structure.get("rotation", 0.0)),
		"player_placed": bool(structure.get("player_placed", false)),
	}


## The other end of the organism, or {} when this mouth
## stands alone (dormant). More than two mouths cannot
## be placed (the one-pair rule caps growth), but a
## co-op merge could in principle strand a third: the
## derived law then pairs with the first other mouth in
## stable order rather than refusing travel outright.
static func pair_for(mouths: Array, mouth_id: String) -> Dictionary:
	for mouth: Dictionary in mouths:
		if String(mouth["id"]) != mouth_id:
			return mouth
	return {}


static func is_whole(mouths: Array) -> bool:
	return mouths.size() >= TUNNEL_MAX_MOUTHS
