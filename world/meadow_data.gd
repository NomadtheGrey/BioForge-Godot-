class_name BioForgeMeadowData
extends RefCounted
## Meadow tables for conversion slice 2.
##
## Provenance: the web reference deals zone (0, 0) as meadow always
## (src/game/world/zones.ts), with the shipped census in
## src/game/world/worldGen.ts: flora 2/2/2/1/1 and fauna 2/2/1.
## Neighboring zones in this slice are plainly marked meadow
## placeholders until slice 4; their cast uses meadow-affinity
## census species plus selected meadow bonus species and the web
## counts/speeds from src/game/creatures/species.ts. Primitive
## body dimensions and colors are DRAFT placeholders for slice 5.
##
## Dictionary shapes:
## fauna: {id:String, name:String, count:int, speed:float,
##   speed_jitter:float, body_scale:Vector3, body_color:Color,
##   accent_color:Color, leg_count:int, feature:String}
## flora: {id:String, name:String, count:int, stem_height:float,
##   crown_scale:Vector3, stem_color:Color, crown_color:Color,
##   form:String}

const FAMILY_ID := "meadow"
const FAMILY_NAME := "Meadow"
const FLORA_DENSITY := 1.2
const FAUNA_DENSITY := 1.2
const GROUND_TINT := Color(0.227, 0.420, 0.208) # web 0x3a6b35
const GROUND_TINT_STRENGTH := 0.25

const NAME_FIRST: Array[String] = [
	"Sunlit", "Verdant", "Gentle", "Golden", "Whispering", "Quiet",
]
const NAME_SECOND: Array[String] = [
	"Vale", "Meadow", "Cradle", "Reach", "Downs", "Expanse",
]

const HOME_FAUNA: Array[Dictionary] = [
	{
		"id": "soft_puff", "name": "Soft-Puff", "count": 2,
		"speed": 1.7, "speed_jitter": 0.1,
		"body_scale": Vector3(0.72, 0.62, 0.72),
		"body_color": Color(0.92, 0.88, 0.72),
		"accent_color": Color(0.45, 0.85, 0.62),
		"leg_count": 0, "feature": "puff",
	},
	{
		"id": "burrow_mouse", "name": "Burrow Mouse", "count": 2,
		"speed": 1.85, "speed_jitter": 0.15,
		"body_scale": Vector3(0.42, 0.34, 0.72),
		"body_color": Color(0.48, 0.34, 0.22),
		"accent_color": Color(0.88, 0.68, 0.58),
		"leg_count": 4, "feature": "ears",
	},
	{
		"id": "chitin_stalker", "name": "Chitin-Stalker", "count": 1,
		"speed": 2.4, "speed_jitter": 0.0,
		"body_scale": Vector3(0.58, 0.52, 1.45),
		"body_color": Color(0.16, 0.13, 0.18),
		"accent_color": Color(0.72, 0.24, 0.18),
		"leg_count": 6, "feature": "spikes",
	},
]

# Placeholder-neighbor cast. Counts and speeds are web values;
# body proportions/colors remain DRAFT until slice 5.
const MEADOW_FAUNA: Array[Dictionary] = [
	{
		"id": "soft_puff", "name": "Soft-Puff", "count": 2,
		"speed": 1.7, "speed_jitter": 0.1,
		"body_scale": Vector3(0.72, 0.62, 0.72),
		"body_color": Color(0.92, 0.88, 0.72),
		"accent_color": Color(0.45, 0.85, 0.62),
		"leg_count": 0, "feature": "puff",
	},
	{
		"id": "burrow_mouse", "name": "Burrow Mouse", "count": 2,
		"speed": 1.85, "speed_jitter": 0.15,
		"body_scale": Vector3(0.42, 0.34, 0.72),
		"body_color": Color(0.48, 0.34, 0.22),
		"accent_color": Color(0.88, 0.68, 0.58),
		"leg_count": 4, "feature": "ears",
	},
	{
		"id": "meadowback", "name": "Meadowback", "count": 2,
		"speed": 1.1, "speed_jitter": 0.1,
		"body_scale": Vector3(1.25, 0.82, 1.75),
		"body_color": Color(0.38, 0.48, 0.25),
		"accent_color": Color(0.76, 0.68, 0.38),
		"leg_count": 4, "feature": "broad_back",
	},
	{
		"id": "meadow_hopper", "name": "Meadow Hopper", "count": 3,
		"speed": 2.2, "speed_jitter": 0.1,
		"body_scale": Vector3(0.34, 0.42, 0.58),
		"body_color": Color(0.35, 0.72, 0.32),
		"accent_color": Color(0.95, 0.82, 0.32),
		"leg_count": 6, "feature": "hopper",
	},
	{
		"id": "sedge_hen", "name": "Sedge Hen", "count": 2,
		"speed": 1.7, "speed_jitter": 0.1,
		"body_scale": Vector3(0.48, 0.55, 0.72),
		"body_color": Color(0.78, 0.62, 0.34),
		"accent_color": Color(0.82, 0.28, 0.20),
		"leg_count": 2, "feature": "beak",
	},
	{
		"id": "valley_goat", "name": "Valley Goat", "count": 2,
		"speed": 1.3, "speed_jitter": 0.1,
		"body_scale": Vector3(0.62, 0.72, 1.05),
		"body_color": Color(0.82, 0.78, 0.68),
		"accent_color": Color(0.36, 0.28, 0.20),
		"leg_count": 4, "feature": "horns",
	},
	{
		"id": "mulch_beetle", "name": "Mulch Beetle", "count": 2,
		"speed": 1.5, "speed_jitter": 0.1,
		"body_scale": Vector3(0.72, 0.34, 0.95),
		"body_color": Color(0.24, 0.18, 0.12),
		"accent_color": Color(0.55, 0.38, 0.18),
		"leg_count": 6, "feature": "shell",
	},
]

const HOME_FLORA: Array[Dictionary] = [
	{
		"id": "lantern_fern", "name": "Lantern Fern", "count": 2,
		"stem_height": 0.75, "crown_scale": Vector3(0.85, 0.55, 0.85),
		"stem_color": Color(0.16, 0.48, 0.24),
		"crown_color": Color(0.55, 0.95, 0.58), "form": "fern",
	},
	{
		"id": "bell_bloom", "name": "Bell-Bloom", "count": 2,
		"stem_height": 1.05, "crown_scale": Vector3(0.52, 0.68, 0.52),
		"stem_color": Color(0.20, 0.55, 0.28),
		"crown_color": Color(0.58, 0.78, 1.0), "form": "bell",
	},
	{
		"id": "petal_mill", "name": "Petal-Mill", "count": 2,
		"stem_height": 1.25, "crown_scale": Vector3(0.95, 0.22, 0.95),
		"stem_color": Color(0.24, 0.50, 0.22),
		"crown_color": Color(0.96, 0.48, 0.72), "form": "petals",
	},
	{
		"id": "sap_weaver", "name": "Sap-Weaver", "count": 1,
		"stem_height": 2.4, "crown_scale": Vector3(1.25, 1.0, 1.25),
		"stem_color": Color(0.36, 0.24, 0.16),
		"crown_color": Color(0.28, 0.62, 0.30), "form": "tree",
	},
	{
		"id": "snap_trap", "name": "Chittering Snap-Trap", "count": 1,
		"stem_height": 0.65, "crown_scale": Vector3(0.72, 0.42, 0.9),
		"stem_color": Color(0.25, 0.52, 0.24),
		"crown_color": Color(0.78, 0.22, 0.28), "form": "trap",
	},
]

# Meadow-affinity census flora for placeholder neighbors. Sap-Weaver
# and Snap-Trap stay home-only here because their web affinities do
# not include meadow; home deals them by the cultivated exception.
const MEADOW_FLORA: Array[Dictionary] = [
	{
		"id": "lantern_fern", "name": "Lantern Fern", "count": 2,
		"stem_height": 0.75, "crown_scale": Vector3(0.85, 0.55, 0.85),
		"stem_color": Color(0.16, 0.48, 0.24),
		"crown_color": Color(0.55, 0.95, 0.58), "form": "fern",
	},
	{
		"id": "bell_bloom", "name": "Bell-Bloom", "count": 2,
		"stem_height": 1.05, "crown_scale": Vector3(0.52, 0.68, 0.52),
		"stem_color": Color(0.20, 0.55, 0.28),
		"crown_color": Color(0.58, 0.78, 1.0), "form": "bell",
	},
	{
		"id": "petal_mill", "name": "Petal-Mill", "count": 2,
		"stem_height": 1.25, "crown_scale": Vector3(0.95, 0.22, 0.95),
		"stem_color": Color(0.24, 0.50, 0.22),
		"crown_color": Color(0.96, 0.48, 0.72), "form": "petals",
	},
]
