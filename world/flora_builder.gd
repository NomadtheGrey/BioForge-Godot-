class_name BioForgeFloraBuilder
extends RefCounted
## Flora body builder (flora fix, 2026-12-13).
##
## Adam spotted cone grass and cone-crowned stand-ins in the
## glow-pass screenshot: flora still wore slice 4's representative
## primitives while creatures had exact web bodies. The web flora
## cases are bespoke per species exactly like the fauna ones (199
## switch cases in src/game/flora/floraMeshes.ts +
## floraMeshesLate.ts), so they got the slice 5 treatment: parts
## extracted to data (world/flora_bodies_<family>.gd) and replayed
## through the same MultiMesh shape buckets, glow buckets included.
## The crown-level dominant-emissive table is retired; emissive
## truth is per part now, as it is for fauna.
##
## Row parsing, bucket keys and part transforms are shared with
## the fauna builder (BioForgeBodyBuilder) — one part-row format
## for all life. This builder owns only the flora tables and the
## flora header shape (no flight fields).
##
## Species dictionary shape: {parts:Array[Dictionary]}
## Part dictionary shape: see BioForgeBodyBuilder.

static var _family_tables: Array = [
	BioForgeFloraBodiesLiving,
	BioForgeFloraBodiesStorm,
	BioForgeFloraBodiesBone,
	BioForgeFloraBodiesPrecursor,
	BioForgeFloraBodiesFrost,
	BioForgeFloraBodiesSaltglass,
	BioForgeFloraBodiesEmber,
	BioForgeFloraBodiesRootwood,
	BioForgeFloraBodiesFungal,
	BioForgeFloraBodiesWetland,
	BioForgeFloraBodiesMeadow,
]

static var _cache: Dictionary = {}


static func has_body(species: String) -> bool:
	return _table().has(species)


static func body_for(species: String) -> Dictionary:
	return _table().get(species, {})


static func bodied_species() -> Array:
	return _table().keys()


static func _table() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	for table in _family_tables:
		_parse_rows(table.ROWS)
	return _cache


static func _parse_rows(rows: Array) -> void:
	var current: Dictionary = {}
	for row: String in rows:
		var fields := row.split("|")
		# A species header has exactly two fields (id and the
		# empty flight slot); parts have seven, or eight when
		# the part glows (emissive field).
		if fields.size() == 2:
			current = {"parts": []}
			_cache[fields[0]] = current
			continue
		(current["parts"] as Array).append(
			BioForgeBodyBuilder.parse_part_row(fields))
