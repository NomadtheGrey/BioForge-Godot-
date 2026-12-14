class_name BioForgeBiomeData
extends RefCounted
## Biome family tables for conversion slice 4.
##
## Provenance: the web reference's src/game/world/biomes.ts
## (family registry, tints, named hybrids, variants) and
## src/game/world/zones.ts (hop bands, name pools). Numbers are
## the web numbers verbatim; ground/decor palettes are DRAFT
## conversion dress derived from each family's web tint.
##
## Family dictionary shape:
## {id:String, name:String, flora_density:float,
##  fauna_density:float, tier:int, min_hops:int, rarity:String,
##  tint:Color, tint_strength:float, ground:Color,
##  decor_a:Color, decor_b:Color, name_first:Array[String],
##  name_second:Array[String]}
## Variant row format (pipe-delimited, extracted from biomes.ts):
## id|family|name|min_hops|rarity|tint_hex|tint_strength|
##   flora_mult|fauna_mult|name_first_csv|name_second_csv

const FAMILIES: Array[Dictionary] = [
	{
		"id": "meadow", "name": "Meadow", "flora_density": 1.2,
		"fauna_density": 1.2, "tier": 0, "min_hops": 0,
		"rarity": "common", "tint": Color(0.227, 0.420, 0.208),
		"tint_strength": 0.25, "ground": Color(0.30, 0.50, 0.24),
		"decor_a": Color(0.24, 0.56, 0.24), "decor_b": Color(0.96, 0.72, 0.38),
		"name_first": ["Sunlit", "Verdant", "Gentle", "Golden", "Whispering", "Quiet"],
		"name_second": ["Vale", "Meadow", "Cradle", "Reach", "Downs", "Expanse"],
	},
	{
		"id": "wetland", "name": "Wetland", "flora_density": 1.1,
		"fauna_density": 1.0, "tier": 0, "min_hops": 1,
		"rarity": "common", "tint": Color(0.055, 0.478, 0.427),
		"tint_strength": 0.5, "ground": Color(0.16, 0.42, 0.34),
		"decor_a": Color(0.20, 0.62, 0.46), "decor_b": Color(0.62, 0.90, 0.84),
		"name_first": ["Turquoise", "Misty", "Mirror", "Still", "Sedge"],
		"name_second": ["Glade", "Marsh", "Fen", "Shallows", "Reach"],
	},
	{
		"id": "fungal", "name": "Fungal", "flora_density": 1.0,
		"fauna_density": 0.8, "tier": 1, "min_hops": 2,
		"rarity": "common", "tint": Color(0.478, 0.180, 0.627),
		"tint_strength": 0.5, "ground": Color(0.30, 0.22, 0.38),
		"decor_a": Color(0.48, 0.30, 0.66), "decor_b": Color(0.72, 0.92, 0.86),
		"name_first": ["Violet", "Spore", "Umbral", "Pale", "Amber"],
		"name_second": ["Cradle", "Hollow", "Thicket", "Grove", "Vault"],
	},
	{
		"id": "ember", "name": "Ember", "flora_density": 0.8,
		"fauna_density": 0.9, "tier": 2, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.761, 0.341, 0.106),
		"tint_strength": 0.55, "ground": Color(0.42, 0.26, 0.18),
		"decor_a": Color(0.62, 0.30, 0.16), "decor_b": Color(1.0, 0.58, 0.22),
		"name_first": ["Prismatic", "Ember", "Ashen", "Scarlet", "Glass"],
		"name_second": ["Verge", "Scar", "Flats", "Crown", "Wastes"],
	},
	{
		"id": "saltglass", "name": "Saltglass", "flora_density": 0.75,
		"fauna_density": 0.7, "tier": 2, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.847, 0.886, 0.863),
		"tint_strength": 0.45, "ground": Color(0.78, 0.82, 0.76),
		"decor_a": Color(0.86, 0.90, 0.84), "decor_b": Color(0.72, 0.86, 0.92),
		"name_first": ["Salt", "White", "Crystal", "Pale", "Singing"],
		"name_second": ["Reach", "Expanse", "Flats", "Silence", "Fields"],
	},
	{
		"id": "frost", "name": "Frost", "flora_density": 0.7,
		"fauna_density": 0.75, "tier": 2, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.812, 0.894, 0.961),
		"tint_strength": 0.5, "ground": Color(0.78, 0.86, 0.92),
		"decor_a": Color(0.88, 0.94, 0.98), "decor_b": Color(0.58, 0.78, 0.94),
		"name_first": ["White", "Silent", "Frozen", "Pale", "Still"],
		"name_second": ["Reach", "Waste", "Silence", "Fields", "Deep"],
	},
	{
		"id": "rootwood", "name": "Rootwood", "flora_density": 1.3,
		"fauna_density": 1.0, "tier": 1, "min_hops": 2,
		"rarity": "common", "tint": Color(0.290, 0.365, 0.137),
		"tint_strength": 0.5, "ground": Color(0.26, 0.38, 0.18),
		"decor_a": Color(0.30, 0.52, 0.22), "decor_b": Color(0.66, 0.54, 0.30),
		"name_first": ["Rooted", "Green", "Ancient", "Towering", "Quiet"],
		"name_second": ["Reach", "Wood", "Arches", "Hollows", "Crown"],
	},
	{
		"id": "precursor", "name": "Precursor", "flora_density": 1.1,
		"fauna_density": 0.8, "tier": 2, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.659, 0.710, 0.420),
		"tint_strength": 0.45, "ground": Color(0.52, 0.58, 0.34),
		"decor_a": Color(0.62, 0.70, 0.36), "decor_b": Color(0.96, 0.86, 0.52),
		"name_first": ["Golden", "Patient", "Ancient", "Ordered", "Quiet"],
		"name_second": ["Garden", "Reach", "Rows", "Terrace", "Fields"],
	},
	{
		"id": "bone", "name": "Bone", "flora_density": 0.9,
		"fauna_density": 0.9, "tier": 2, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.847, 0.812, 0.722),
		"tint_strength": 0.5, "ground": Color(0.70, 0.64, 0.50),
		"decor_a": Color(0.82, 0.76, 0.60), "decor_b": Color(0.92, 0.84, 0.66),
		"name_first": ["Quiet", "Ancient", "Bleached", "Patient", "Vast"],
		"name_second": ["Rest", "Fields", "Graveyard", "Reach", "Flats"],
	},
	{
		"id": "storm", "name": "Storm", "flora_density": 0.85,
		"fauna_density": 0.8, "tier": 3, "min_hops": 3,
		"rarity": "uncommon", "tint": Color(0.420, 0.486, 0.549),
		"tint_strength": 0.5, "ground": Color(0.38, 0.44, 0.48),
		"decor_a": Color(0.46, 0.56, 0.62), "decor_b": Color(0.92, 0.88, 0.58),
		"name_first": ["Charged", "Humming", "Restless", "Bright", "Wild"],
		"name_second": ["Reach", "Flats", "Fields", "Sands", "Country"],
	},
	{
		"id": "living", "name": "Living", "flora_density": 1.25,
		"fauna_density": 0.9, "tier": 3, "min_hops": 3,
		"rarity": "rare", "tint": Color(0.290, 0.208, 0.376),
		"tint_strength": 0.5, "ground": Color(0.34, 0.24, 0.42),
		"decor_a": Color(0.42, 0.28, 0.56), "decor_b": Color(0.86, 0.52, 0.72),
		"name_first": ["Breathing", "Patient", "Vast", "Gentle", "Deep"],
		"name_second": ["Valley", "Vale", "Reach", "Hollow", "Body"],
	},
]

# Hop bands (zones.ts ZONE_BIOME_BANDS verbatim): which families
# are on the table at each Manhattan distance, and their weights.
# A family's first band appearance IS its min_hops gate.
const BANDS: Array[Dictionary] = [
	{"max_hops": 0, "table": [["meadow", 1.0]]},
	{"max_hops": 1, "table": [["meadow", 0.45], ["wetland", 0.55]]},
	{"max_hops": 2, "table": [["meadow", 0.15], ["wetland", 0.3], ["fungal", 0.3], ["rootwood", 0.25]]},
	{"max_hops": 3, "table": [["wetland", 0.1], ["fungal", 0.18], ["ember", 0.16], ["saltglass", 0.1], ["frost", 0.1], ["rootwood", 0.05], ["precursor", 0.13], ["bone", 0.1], ["storm", 0.05], ["living", 0.03]]},
	{"max_hops": 4, "table": [["fungal", 0.2], ["ember", 0.25], ["saltglass", 0.14], ["frost", 0.14], ["rootwood", 0.05], ["precursor", 0.1], ["bone", 0.05], ["storm", 0.04], ["living", 0.03]]},
	{"max_hops": 999999, "table": [["fungal", 0.15], ["ember", 0.28], ["saltglass", 0.18], ["frost", 0.15], ["precursor", 0.1], ["bone", 0.05], ["storm", 0.05], ["living", 0.04]]},
]

# Named hybrids (biomes.ts HYBRID_DEFS): the margin countries.
# tint_hex "" = blend the two family tints. strength = chance the
# margin takes where the pair borders (per zone roll).
const NAMED_HYBRIDS: Array[Dictionary] = [
	{"id": "ember|wetland", "name": "The Scalding Fens", "tint_hex": "6b7a6e", "tint_strength": 0.5, "flora_mult": 1.05, "fauna_mult": 0.9, "strength": 0.4},
	{"id": "fungal|meadow", "name": "The Mulchwood", "tint_hex": "", "tint_strength": 0.0, "flora_mult": 1.2, "fauna_mult": 0.95, "strength": 0.35},
	{"id": "saltglass|wetland", "name": "The Brine Shallows", "tint_hex": "", "tint_strength": 0.0, "flora_mult": 1.0, "fauna_mult": 1.0, "strength": 0.35},
	{"id": "ember|storm", "name": "The Iron Ashes", "tint_hex": "5d5648", "tint_strength": 0.55, "flora_mult": 0.85, "fauna_mult": 0.85, "strength": 0.3},
	{"id": "frost|rootwood", "name": "The Frozen Forest", "tint_hex": "9db8a6", "tint_strength": 0.45, "flora_mult": 1.0, "fauna_mult": 0.9, "strength": 0.35},
	{"id": "frost|wetland", "name": "The Cold Marsh", "tint_hex": "", "tint_strength": 0.0, "flora_mult": 0.95, "fauna_mult": 0.9, "strength": 0.3},
	{"id": "meadow|rootwood", "name": "The Hedgewood", "tint_hex": "", "tint_strength": 0.0, "flora_mult": 1.15, "fauna_mult": 1.0, "strength": 0.35},
]

# Pairs that can NEVER margin (biomes.ts NO_HYBRID_PAIRS).
const NO_HYBRID_PAIRS: Array[String] = ["ember|frost"]

# Unnamed pairs still blend at this strength (hybridForPair's
# default): "The <second> Marches", densities unmodified.
const DEFAULT_HYBRID_STRENGTH := 0.18

const RARITY_ROLL_WEIGHT := {"common": 1.0, "uncommon": 0.55, "rare": 0.25}

const VARIANT_ROWS: Array[String] = [
	"fungal_hollow|fungal|Fungal Hollow|3|uncommon|0x5b21b6|0.65|1.15|0.8|Spore,Umbral,Violet,Silent,Pale|Hollow,Cathedral,Thicket,Vault,Deep",
	"mycelium_web|fungal|The Mycelium Web|2|uncommon|0x4c1d95|0.55|1.25|0.85|Woven,Vast,Patient,Silent,Deep|Web,Network,Reach,Threads,Knot",
	"glowfen|fungal|The Glowfen|2|uncommon|0x365a6e|0.45|1.15|0.9|Glowing,Bright,Soft,Pale,Kind|Fen,Pools,Lights,Marsh,Glow",
	"petrified_grove|fungal|The Petrified Grove|3|rare|0x6e6a75|0.55|0.55|0.7|Stone,Silent,Ancient,Grey,Patient|Grove,Giants,Rest,Forest,Stand",
	"mirror_marsh|wetland|Mirror Marsh|2|uncommon|0x8fd0c8|0.55|1.05|1.15|Still,Glass,Silver,Mirror,Pale|Mere,Marsh,Pools,Shallows,Fen",
	"ember_scar|ember|Ember Scar|4|uncommon|0xd9481c|0.6|0.9|1.0|Scarlet,Searing,Burnt,Ashen,Prismatic|Scar,Wound,Verge,Crown,Flats",
	"ashen_drift|ember|Ashen Drift|4|uncommon|0x8f8694|0.5|0.8|0.9|Silent,Grey,Muffled,Pale,Deep|Drift,Ashes,Quiet,Fall,Hush",
	"obsidian_garden|ember|Obsidian Garden|4|uncommon|0x2e2140|0.5|1.1|0.9|Black,Glass,Violet,Silent,Sharp|Garden,Beds,Crown,Reach,Bloom",
	"saltglass_flats|saltglass|The Flats|3|uncommon|0xe8f0ec|0.55|0.9|0.9|White,Silent,Blinding,Endless,Salt|Flats,Silence,Pan,Reach,White",
	"saltglass_thaw|saltglass|The Thaw|4|uncommon|0xbcd6de|0.5|1.0|0.85|Thawing,Frozen,Weeping,Pale,Cracked|Thaw,Reach,Flats,Silence,Cradle",
	"saltglass_prism|saltglass|The Prism Beds|4|rare|0xc4b5e0|0.45|1.2|0.8|Prism,Rainbow,Singing,Glass,Bright|Beds,Garden,Reach,Fields,Crown",
	"frost_stillwhite|frost|The Stillwhite|3|uncommon|0xe6f0f8|0.6|0.85|0.9|Still,White,Silent,Patient,Vast|White,Stillness,Reach,Quiet,Plain",
	"frost_fangs|frost|The Ice Fangs|4|uncommon|0xbcd8ee|0.5|1.1|0.85|Brittle,Sharp,Frozen,Pale,Tall|Fangs,Teeth,Spires,Reach,Stand",
	"frost_singing|frost|The Singing Ice|4|rare|0xd6ecfa|0.5|0.9|0.9|Singing,Booming,Bright,Glass,Patient|Ice,Lake,Mirror,Field,Deep",
	"rootwood_canopy|rootwood|Rootwood Canopy|2|uncommon|0x5d7a2e|0.5|1.15|1.0|High,Bright,Green,Vast,Old|Canopy,Crown,Reach,Roof,Arches",
	"rootwood_underroot|rootwood|The Underroot|3|uncommon|0x2f3d1e|0.65|1.1|0.9|Dark,Deep,Quiet,Rooted,Low|Underroot,Shade,Hollows,Vault,Dark",
	"rootwood_rootfall|rootwood|The Rootfall|3|uncommon|0x6b4f2a|0.45|1.3|1.0|Fallen,Great,Split,Old,Resting|Rootfall,Giant,Rest,Reach,Grave",
	"precursor_garden|precursor|Precursor Garden|3|uncommon|0xbcc97e|0.5|1.25|0.9|Golden,Patient,Ordered,Bright,Old|Garden,Rows,Spiral,Terrace,Court",
	"precursor_untended|precursor|The Untended|3|uncommon|0x3d5222|0.6|1.3|1.1|Wild,Feral,Lost,Tangled,Deep|Untended,Garden,Tangle,Rows,Deep",
	"precursor_tending|precursor|The Tending Field|4|rare|0xc2cf8a|0.45|1.1|0.8|Standing,Patient,Iron,Bright,Old|Tending,Field,Rows,Works,Court",
	"bonefields|bone|The Bonefields|3|uncommon|0xe2dac6|0.55|1.0|1.0|Bleached,Quiet,Old,Patient,Dry|Fields,Bones,Rest,Shards,Flats",
	"marrow_flats|bone|The Marrow Flats|3|uncommon|0xcfc39e|0.5|1.3|0.9|Rich,Warm,Deep,Quiet,Old|Marrow,Flats,Fields,Rest,Soil",
	"leviathan_graveyard|bone|Leviathan Graveyard|4|rare|0xdcd2ba|0.5|1.1|0.8|Great,Silent,Ancient,Patient,Vast|Rest,Graveyard,Ribs,Quiet,Fall",
	"charged_flats|storm|The Charged Flats|3|common|0x7d93a8|0.5|1.05|1.0|Charged,Humming,Bright,Static,Open|Flats,Fields,Reach,Plains,Sands",
	"magnetic_dunes|storm|Magnetic Dunes|4|rare|0x2b2b30|0.6|0.7|0.8|Black,Iron,Singing,Dark,Deep|Dunes,Sands,Fields,Reach,Drift",
	"skyfall_basin|storm|Skyfall Basin|4|rare|0xa8c8d8|0.45|1.3|0.9|Calm,Bright,Open,Patient,High|Basin,Skyfall,Bowl,Fields,Rest",
	"welcoming_valley|living|Welcoming Valley|3|uncommon|0x6b4a7a|0.45|1.35|1.05|Welcoming,Gentle,Open,Warm,Kind|Valley,Vale,Arms,Reach,Rest",
	"hungry_valley|living|Hungry Valley|3|rare|0x4a2438|0.55|1.1|0.9|Hungry,Patient,Waiting,Deep,Red|Valley,Vale,Maw,Reach,Throat",
	"twominded_valley|living|Two-Minded Valley|4|rare|0x54355e|0.5|1.2|1.0|Two-Minded,Divided,Strange,Patient,Vast|Valley,Vale,Body,Reach,Heart",
]

static var _variant_cache: Array[Dictionary] = []


static func family(id: String) -> Dictionary:
	for def: Dictionary in FAMILIES:
		if String(def["id"]) == id:
			return def
	return FAMILIES[0]


static func variants() -> Array[Dictionary]:
	if _variant_cache.is_empty():
		for row: String in VARIANT_ROWS:
			var p := row.split("|")
			_variant_cache.append({
				"id": p[0], "family": p[1], "name": p[2],
				"min_hops": int(p[3]), "rarity": p[4],
				"tint": Color.html(p[5].trim_prefix("0x")),
				"tint_strength": float(p[6]),
				"flora_mult": float(p[7]), "fauna_mult": float(p[8]),
				"name_first": _split_csv(p[9]),
				"name_second": _split_csv(p[10]),
			})
	return _variant_cache


static func variants_for_family(family_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in variants():
		if String(def["family"]) == family_id:
			out.append(def)
	return out


static func _split_csv(text: String) -> Array[String]:
	var out: Array[String] = []
	for part: String in text.split(","):
		out.append(part)
	return out
