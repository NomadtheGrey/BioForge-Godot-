class_name BioForgeSky
extends Node3D
## The sky (parity P2, Adam, 2026-12-13): day/night cycle, the
## binary suns, the ringed giant, and the seeded star field —
## ported from the web build's skyRig.ts + threeEngine palette
## pass (Adam's spec, 2026-10-16: "Binary sun, ten minutes per
## planet rotation, stars and a huge moon at night" — refined to
## a huge RINGED PLANET whose pale shine is the night's light).
##
## THE CLOCK: one rotation is 600 s (web SKY_DAY_MS, the same day
## the One Law's absence clock and age field already count).
## Phase convention is the web's, load-bearing and shared:
## 0.25 = sunrise, 0.5 = noon, 0.75 = sunset, 0 = midnight.
## A fresh world starts at 0.35 (web App state). The phase
## advances with play time exactly as the web host advanced it
## (+1/600 per second); persisting it rides the saves slice —
## until then every launch is a fresh morning, and that seam is
## named here rather than hidden. The world's AGE (HUD Day N,
## moon drift) is the other clock: wall-clock from creation,
## owned by the parked store, read through set_world_day_float.
## Two clocks, as the web keeps them; this module owns the phase
## and the dayness every future system (visor gate, lantern)
## will read from here.
##
## THE SKY LAW (Adam, 2026-10-18): bodies rise in the EAST (+x)
## and set in the WEST. One path function carries both suns, the
## giant on its mirrored night path, and the lights.
##
## Not yet ported (Shelf 1 dome dressing, named so it is not
## forgotten): constellations, nebulae, galaxies, the comet
## roster, meteors, aurora. The calendar math for those lives in
## web skyCalendar.ts; they land as their own batch.
##
## Parity P5 batch 2, cavern dark: underground there is no day
## (web setCavernMode/applyCavernLighting). While a cavern
## instance stands open, this module — the one writer of
## environment and sky lights — holds the permanent dark:
## background/fog wear the cave's tinted dark, fog thickens
## with depth, sun/companion sink to a whisper, bodies and
## stars hide. The phase clock keeps advancing (web cycle
## runs on underground); dayness() still reports the surface
## phase for the future visor gate, whose lift is equipment
## and rides tools/crafting, not this batch.
##
## Parity P5 batch 3, ruin gloom: no ceiling — the roofs fell
## in — so dim daylight leaks (web setRuinMode: dir 0.32,
## hemi 0.38, ambient 0.30, background/fog #10151c, fog
## 0.03 FogExp2). Brighter than cavern dark, darker than any
## surface hour; bodies/stars hide so the surface sky never
## reads through the ruin. The Biolume Visor's ambient lift
## (web 0.42) is equipment and rides tools/crafting.

const DAY_SECONDS := 600.0
const FRESH_PHASE := 0.35
const SKY_RADIUS := 165.0
const STAR_SHELL := 178.0

# Web palette (threeEngine.setDayNightTime), exact hexes.
const SKY_NIGHT := Color(0.0196, 0.0314, 0.0667) # 0x050811
const SKY_DAY := Color(0.576, 0.788, 0.831) # 0x93c9d4
const SKY_TWILIGHT := Color(1.0, 0.604, 0.361) # 0xff9a5c
const LIGHT_NIGHT := Color(0.741, 0.827, 1.0) # 0xbdd3ff planetshine
const LIGHT_DAY := Color(1.0, 0.953, 0.839) # 0xfff3d6
const COMPANION_LIGHT := Color(1.0, 0.851, 0.627) # 0xffd9a0

# Light/ambient strengths are DRAFT adaptations: Three.js and
# Godot do not share units, so the web curves (dir 0.3+1.15d,
# companion 0.55d, hemi 0.22+0.58d, ambient 0.45+0.45d) are
# re-based to Godot energies that read the same. Adam's pin
# pass owns the final numbers.
const SUN_ENERGY_NIGHT := 0.22
const SUN_ENERGY_DAY := 1.0
const COMPANION_ENERGY_DAY := 0.5
const AMBIENT_ENERGY_NIGHT := 0.16
const AMBIENT_ENERGY_DAY := 0.45
const AMBIENT_COLOR_NIGHT := Color(0.17, 0.19, 0.32)
const AMBIENT_COLOR_DAY := Color(0.55, 0.62, 0.72)
# Web fog is FogExp2 density 0.018, color = sky * 0.82. Godot's
# exponential fog curve differs; density is DRAFT-tuned so the
# 3x3 reads through haze the way the web's does.
const FOG_DENSITY := 0.0045

## The phase, 0..1. The one clock this module owns.
var phase: float = FRESH_PHASE
var _elapsed_cycles: int = 0
var _world_day_float: float = 0.0
var _camera: Camera3D
var _environment: Environment
var _sun_light: DirectionalLight3D
var _companion_light: DirectionalLight3D
var _sun_mesh_a: MeshInstance3D
var _sun_glow_a: MeshInstance3D
var _sun_mesh_b: MeshInstance3D
var _sun_glow_b: MeshInstance3D
var _planet_group: Node3D
var _moons: Array[Dictionary] = []
var _star_dome: Node3D
var _star_materials: Array[Dictionary] = []
# Cavern dark state (P5 batch 2): depth 0 = surface sky.
var _cavern_depth := 0
# Ruin gloom state (P5 batch 3).
var _ruin_gloom := false
## Visor treatments (batch 4): sky stays the one
## environment writer; main drives these from the worn
## derivations + country read.
var _biolume_visor := false
var _shade_visor := false
var _cavern_dark := Color(0.0078, 0.0078, 0.0314) # 0x020208


# ---------------------------------------------------------------------------
# Pure phase math (the web formulas, verbatim) — no scene needed,
# so the driven test can pin them headless.
# ---------------------------------------------------------------------------

## Signed sun elevation: +1 noon, -1 midnight, 0 at both horizons.
static func sun_signed_at(p: float) -> float:
	return sin(PI * (p - 0.25) / 0.5)


## Dayness 0..1: smoothstep across the horizon band, so dawn and
## dusk are journeys. The visor's dark-gate reads dayness < 0.25.
static func dayness_at(p: float) -> float:
	return smoothstep(-0.12, 0.3, sun_signed_at(p))


## Twilight factor: peaks AT the horizons, warms the sky.
static func twilight_at(p: float) -> float:
	return clampf(1.0 - absf(sun_signed_at(p)) / 0.4, 0.0, 1.0)


## The sky background ramp: night -> day by dayness, warmed by
## twilight. Fog color is this times 0.82 (web).
static func sky_color_at(p: float) -> Color:
	var dayness := dayness_at(p)
	var twilight := twilight_at(p)
	return SKY_NIGHT.lerp(SKY_DAY, dayness).lerp(
		SKY_TWILIGHT, twilight * 0.38 * (1.0 - dayness * 0.5))


## THE SKY LAW path: t=0 stands on the +x (east) horizon, t=1 on
## the -x (west); elevation is the sine of the crossing. The
## 0.38 z-tilt rides the path south of zenith, as the web has it.
static func path_dir(t: float) -> Vector3:
	var el := sin(PI * t)
	var az := PI * t
	return Vector3(cos(az) * 0.92, el, 0.38).normalized()


## The phase read as a 24-hour dial (web HUD): 0.25 = 06:00.
static func clock_text(p: float) -> String:
	# The epsilon keeps exact dial points (0.35 = 08:24) from
	# flooring a float hair under their minute.
	var minutes := int(floor(p * 24.0 * 60.0 + 0.001)) % (24 * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## The binary in mutual orbit: barycenter on the day path, the
## red giant hugging it (7.5), the companion swinging wide (13),
## one revolution per rotation, inclined (squash 0.7). Returns
## [dir_a, dir_b]. Angles derive from the shared phase, so every
## client sees the same configuration (web skyRig.update).
static func sun_dirs_at(p: float) -> Array[Vector3]:
	var day_t := clampf((p - 0.25) / 0.5, 0.0, 1.0)
	var bary := path_dir(day_t)
	var side := bary.cross(Vector3.UP).normalized()
	var upv := side.cross(bary).normalized()
	var orb := TAU * (p + 0.13)
	var off := side * cos(orb) + upv * (sin(orb) * 0.7)
	var dir_a := (bary * SKY_RADIUS + off * 7.5).normalized()
	var dir_b := (bary * SKY_RADIUS - off * 13.0).normalized()
	return [dir_a, dir_b]


## The giant's night-band parameter, or -1 while it is down.
static func planet_t_at(p: float) -> float:
	if p >= 0.75:
		return (p - 0.75) / 0.5
	if p < 0.25:
		return (p + 0.25) / 0.5
	return -1.0


# ---------------------------------------------------------------------------
# Live state
# ---------------------------------------------------------------------------

func setup(camera: Camera3D, environment: Environment) -> void:
	_camera = camera
	_environment = environment
	_build_lights()
	_build_bodies()
	_build_stars()
	_apply(0.0)


## The world's wall-clock age in days (parked store's clock).
## Moon drift reads it; the phase never does.
func set_world_day_float(days: float) -> void:
	_world_day_float = days


func dayness() -> float:
	return dayness_at(phase)


## Elapsed rotations this session, fractional — the phase clock
## in day units, aligned with the One Law's 600 s day.
func elapsed_days() -> float:
	return float(_elapsed_cycles) + phase


## Test/debug seam: jump the phase (the playtest kit's future
## time controls land here too).
func set_phase(p: float) -> void:
	phase = fposmod(p, 1.0)
	_apply(0.0)


## Enter the cavern dark (web setCavernMode): permanent dark
## wearing the surface family's tint, pre-faded by depth in
## the cavern meta. One writer — _apply holds the values
## until clear_cavern_dark, exactly as web's
## applyCavernLighting owns them underground.
func set_cavern_dark(depth_level: int, tint: Dictionary) -> void:
	_cavern_depth = maxi(1, depth_level)
	_cavern_dark = Color(0.0078, 0.0078, 0.0314) # 0x020208
	if not tint.is_empty():
		_cavern_dark = _cavern_dark.lerp(
			tint["color"], float(tint["strength"]))
	_apply(0.0)


## Surface restore (web setCavernMode off): the day/night
## setter re-applies sun/ambient/background/fog.
func clear_cavern_dark() -> void:
	_cavern_depth = 0
	if _environment != null:
		_environment.fog_density = FOG_DENSITY
	_apply(0.0)


func in_cavern_dark() -> bool:
	return _cavern_depth > 0


## Enter the ruin gloom (web setRuinMode on): dim daylight
## through the fallen roof. One writer, as cavern dark.
func set_ruin_gloom() -> void:
	_ruin_gloom = true
	_apply(0.0)


## Surface restore (web setRuinMode off).
func clear_ruin_gloom() -> void:
	_ruin_gloom = false
	if _environment != null:
		_environment.fog_density = FOG_DENSITY
	_apply(0.0)


func in_ruin_gloom() -> bool:
	return _ruin_gloom


## Biolume Visor (web setBiolumeVisor): cavern whisper
## lifts and fog thins so living light reads at distance;
## ruin gloom lifts a step (web ambient 0.30 -> 0.42,
## ratio kept on the Godot re-base). The brow-glow light
## itself is main's; dead country gets only that.
func set_biolume_visor(active: bool) -> void:
	if _biolume_visor == active:
		return
	_biolume_visor = active
	_apply(0.0)


## Shade Visor (web setShadeVisor): glare country dims
## to bearable — web trims exposure 1.15 -> 0.9; Godot
## carries the ratio as adjustment brightness DRAFT.
func set_shade_visor(active: bool) -> void:
	if _shade_visor == active:
		return
	_shade_visor = active
	if _environment == null:
		return
	_environment.adjustment_enabled = active
	_environment.adjustment_brightness = 0.9 / 1.15


func _process(delta: float) -> void:
	phase += delta / DAY_SECONDS
	if phase >= 1.0:
		phase -= 1.0
		_elapsed_cycles += 1
	_apply(delta)


func _apply(_delta: float) -> void:
	if _camera == null:
		return
	# The dome follows the camera so it is never approached.
	global_position = _camera.global_position
	if _cavern_depth > 0:
		_apply_cavern_dark()
		return
	if _ruin_gloom:
		_apply_ruin_gloom()
		return
	_sun_light.shadow_enabled = true
	var dayness := dayness_at(phase)
	var sky := sky_color_at(phase)
	if _environment != null:
		_environment.background_color = sky
		_environment.ambient_light_color = AMBIENT_COLOR_NIGHT.lerp(
			AMBIENT_COLOR_DAY, dayness)
		_environment.ambient_light_energy = lerpf(
			AMBIENT_ENERGY_NIGHT, AMBIENT_ENERGY_DAY, dayness)
		_environment.fog_light_color = sky * 0.82
	# Stars fade on the one signal, each layer by its max (web:
	# starMaterial.opacity = (1 - dayness) * 0.95).
	_star_dome.visible = true
	var night_f := clampf((1.0 - dayness) * 0.95 / 0.95, 0.0, 1.0)
	for entry: Dictionary in _star_materials:
		var mat: ShaderMaterial = entry["material"]
		mat.set_shader_parameter("night_alpha", float(entry["max"]) * night_f)
	_star_dome.rotation.y = -phase * 0.8
	# The binary suns.
	var day_t := (phase - 0.25) / 0.5
	var in_day_band := day_t >= -0.04 and day_t <= 1.04
	var dirs := sun_dirs_at(phase)
	_sun_mesh_a.visible = in_day_band
	_sun_glow_a.visible = in_day_band
	_sun_mesh_b.visible = in_day_band
	_sun_glow_b.visible = in_day_band
	_sun_mesh_a.position = dirs[0] * SKY_RADIUS
	_sun_glow_a.position = dirs[0] * (SKY_RADIUS + 1.0)
	_sun_mesh_b.position = dirs[1] * SKY_RADIUS
	_sun_glow_b.position = dirs[1] * (SKY_RADIUS + 1.0)
	# The ringed giant on the mirrored night path.
	var planet_t := planet_t_at(phase)
	var planet_up := planet_t >= 0.0
	_planet_group.visible = planet_up
	var dir_p := path_dir(0.5)
	if planet_up:
		dir_p = path_dir(clampf(planet_t, 0.0, 1.0))
		_planet_group.position = dir_p * SKY_RADIUS
		_planet_group.look_at(_camera.global_position, Vector3.UP)
		for i in range(_moons.size()):
			var moon: Dictionary = _moons[i]
			var a := TAU * (phase * float(moon["orbits"])
				+ float(moon["phase"])
				+ float(moon["drift"]) * _world_day_float)
			var mesh: MeshInstance3D = moon["mesh"]
			mesh.position = Vector3(
				cos(a) * float(moon["orbit_r"]),
				sin(a) * float(moon["orbit_r"]) * float(moon["squash"]),
				sin(a) * float(moon["depth"]))
	# Lights ride their bodies. At night the primary repositions
	# to the giant — planetshine (web sunSigned < -0.12).
	var cam := _camera.global_position
	_sun_light.light_color = LIGHT_NIGHT.lerp(LIGHT_DAY, dayness)
	_sun_light.light_energy = lerpf(SUN_ENERGY_NIGHT, SUN_ENERGY_DAY, dayness)
	_companion_light.light_energy = COMPANION_ENERGY_DAY * dayness
	if sun_signed_at(phase) >= -0.12:
		_aim_light(_sun_light, cam + dirs[0] * 70.0, cam)
		_aim_light(_companion_light, cam + dirs[1] * 70.0, cam)
		return
	_aim_light(_sun_light, cam + dir_p * 70.0, cam)
	_companion_light.light_energy = 0.0


## The cavern's darkness values, written in ONE place (web
## applyCavernLighting): a whisper of global light so
## silhouettes read; real visibility comes from fungus glow
## and portal lights. Each depth level down is darker still
## — fog thickens, the whisper thins. Strengths are DRAFT
## re-bases of web's (dir 0.03-sink, hemi 0.08, ambient
## 0.05-sink, fog 0.055+sink FogExp2).
func _apply_cavern_dark() -> void:
	var sink := float(maxi(0, _cavern_depth - 1))
	if _environment != null:
		_environment.background_color = _cavern_dark
		_environment.ambient_light_color = _cavern_dark.lerp(
			Color(0.35, 0.35, 0.5), 0.35)
		# Visor lift (web applyCavernLighting): ambient
		# whisper x4, fog x0.6 — ratios kept, base DRAFT.
		var ambient := maxf(0.03, 0.06 - sink * 0.01)
		var fog := 0.014 + sink * 0.0035
		if _biolume_visor:
			ambient = maxf(0.12, ambient * 4.0)
			fog *= 0.6
		_environment.ambient_light_energy = ambient
		_environment.fog_light_color = _cavern_dark
		_environment.fog_density = fog
	# No shadows underground: the surface world sits between
	# the sun and the instance space and would shadow it all.
	_sun_light.shadow_enabled = false
	_sun_light.light_energy = maxf(0.01, 0.025 - sink * 0.006)
	_companion_light.light_energy = 0.0
	_sun_mesh_a.visible = false
	_sun_glow_a.visible = false
	_sun_mesh_b.visible = false
	_sun_glow_b.visible = false
	_planet_group.visible = false
	_star_dome.visible = false


## The ruin's gloom values, written in ONE place (web
## setRuinMode): background/fog #10151c, a dim directional
## leak from above, ambient high enough that stone reads and
## glow still carries. Strengths DRAFT re-bases of web's.
func _apply_ruin_gloom() -> void:
	var gloom := Color.html("10151c")
	if _environment != null:
		_environment.background_color = gloom
		_environment.ambient_light_color = Color(0.35, 0.4, 0.5)
		_environment.ambient_light_energy = 0.63 \
			if _biolume_visor else 0.45
		_environment.fog_light_color = gloom
		_environment.fog_density = 0.008
	var cam := _camera.global_position
	_sun_light.shadow_enabled = false
	_sun_light.light_color = Color(0.85, 0.88, 0.95)
	_sun_light.light_energy = 0.45
	_aim_light(_sun_light, cam + Vector3(18.0, 70.0, 10.0), cam)
	_companion_light.light_energy = 0.0
	_sun_mesh_a.visible = false
	_sun_glow_a.visible = false
	_sun_mesh_b.visible = false
	_sun_glow_b.visible = false
	_planet_group.visible = false
	_star_dome.visible = false


func _aim_light(light: DirectionalLight3D, from: Vector3, at: Vector3) -> void:
	light.global_position = from
	light.look_at(at, Vector3.UP)


# ---------------------------------------------------------------------------
# Construction: lights, bodies, stars. All procedural — no image
# assets anywhere in the project (the web painters' own rule).
# ---------------------------------------------------------------------------

func _build_lights() -> void:
	# The primary keeps the shadows; the companion casts none
	# (web skyRig). At night the primary becomes planetshine.
	_sun_light = DirectionalLight3D.new()
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_max_distance = 220.0
	add_child(_sun_light)
	_companion_light = DirectionalLight3D.new()
	_companion_light.light_color = COMPANION_LIGHT
	add_child(_companion_light)
	if _environment != null:
		_environment.fog_enabled = true
		_environment.fog_density = FOG_DENSITY
		_environment.fog_sky_affect = 0.0


func _disc(radius: float, texture: Texture2D, alpha: float,
		priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 2.0, radius * 2.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = texture
	mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = priority
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


func _build_bodies() -> void:
	# The binary, re-cast (Adam, 2026-10-16): a RED GIANT primary
	# and a smaller blue-white companion. Radii/colors/opacities
	# are the web discs' own numbers at SKY_RADIUS.
	_sun_glow_a = _disc(36.0, _radial_texture(Color(1.0, 0.353, 0.165)), 0.3, -12)
	_sun_mesh_a = _disc(17.0, _radial_texture(Color(1.0, 0.478, 0.251)), 1.0, -10)
	_sun_glow_b = _disc(11.0, _radial_texture(Color(0.667, 0.769, 1.0)), 0.22, -12)
	_sun_mesh_b = _disc(5.0, _radial_texture(Color(0.863, 0.918, 1.0)), 1.0, -10)
	add_child(_sun_glow_a)
	add_child(_sun_mesh_a)
	add_child(_sun_glow_b)
	add_child(_sun_mesh_b)
	# The ringed giant: 32-radius face, rings to 62 — over 20
	# degrees of sky, genuinely humongous against the suns' 7.
	_planet_group = Node3D.new()
	add_child(_planet_group)
	var planet_glow := _disc(38.0, _radial_texture(Color(0.812, 0.878, 0.961)), 0.13, -12)
	planet_glow.position.z = -0.05
	_planet_group.add_child(planet_glow)
	var face := _disc(32.0, _gas_giant_texture(), 1.0, -10)
	_planet_group.add_child(face)
	var ring_quad := QuadMesh.new()
	ring_quad.size = Vector2(124.0, 124.0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_texture = _ring_texture()
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mat.disable_fog = true
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring_mat.render_priority = -10
	var ring := MeshInstance3D.new()
	ring.mesh = ring_quad
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x = PI / 2.35
	ring.position.z = -0.01
	_planet_group.add_child(ring)
	# Three moons on inclined orbits — one inside the rings, one
	# threading them, one well outside (web moonDefs + calendar
	# drift; moon 0 is the metronome, drift 0).
	var moon_defs: Array[Dictionary] = [
		{"radius": 3.1, "orbit_r": 41.0, "orbits": 5.0, "phase": 0.12,
			"base": Color(0.725, 0.761, 0.8), "patch": Color(0.494, 0.533, 0.58),
			"seed": 4401, "squash": 0.42, "depth": 9.0, "drift": 0.0},
		{"radius": 4.4, "orbit_r": 56.0, "orbits": 3.0, "phase": 0.55,
			"base": Color(0.847, 0.788, 0.659), "patch": Color(0.659, 0.537, 0.361),
			"seed": 4402, "squash": 0.36, "depth": 12.0, "drift": 0.017},
		{"radius": 2.6, "orbit_r": 76.0, "orbits": 2.0, "phase": 0.83,
			"base": Color(0.812, 0.878, 0.91), "patch": Color(0.561, 0.698, 0.769),
			"seed": 4403, "squash": 0.5, "depth": 14.0, "drift": 0.029},
	]
	for def: Dictionary in moon_defs:
		var mesh := _disc(float(def["radius"]),
			_moon_texture(def["base"], def["patch"], int(def["seed"])), 1.0, -9)
		_planet_group.add_child(mesh)
		_moons.append({
			"mesh": mesh, "orbit_r": def["orbit_r"], "orbits": def["orbits"],
			"phase": def["phase"], "squash": def["squash"],
			"depth": def["depth"], "drift": def["drift"],
		})


## The seeded star field (web night dome, field layer): 950
## stars, ~55% crowding toward a tilted galactic band, the
## magnitude law (a few bright, many dim) dealt into three size
## layers. Same seed and LCG as the web, so the firmament is the
## same sky. Constellations/nebulae/galaxies ride a later batch.
func _build_stars() -> void:
	_star_dome = Node3D.new()
	add_child(_star_dome)
	var rng := _Lcg.new(987123)
	var band_normal := Vector3(0.42, 1.0, 0.3).normalized()
	var band_u := band_normal.cross(Vector3(0, 0, 1)).normalized()
	var band_v := band_normal.cross(band_u).normalized()
	# Three size layers; quad sizes are DRAFT translations of the
	# web's 1.3/1.9/2.7 px points at STAR_SHELL.
	var layers: Array[Dictionary] = [
		{"size": 0.55, "max": 0.72, "pos": [], "col": []},
		{"size": 0.8, "max": 1.0, "pos": [], "col": []},
		{"size": 1.15, "max": 0.95, "pos": [], "col": []},
	]
	for i in range(950):
		var d: Vector3
		if rng.next() < 0.55:
			var a := rng.next() * TAU
			var off := ((rng.next() + rng.next() + rng.next()) / 1.5 - 1.0) * 0.21
			d = (band_u * cos(a) + band_v * sin(a) + band_normal * off).normalized()
			if d.y < 0.03:
				d.y = 0.03 + rng.next() * 0.1
			d = d.normalized()
		else:
			var az := rng.next() * TAU
			var el := asin(rng.next() * 0.98 + 0.01)
			d = Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
		var bright := 0.22 + 0.78 * pow(rng.next(), 3.0)
		var layer: Dictionary = layers[2 if bright > 0.72 else (1 if bright > 0.45 else 0)]
		var tint := rng.next()
		var tr := 1.0 if tint > 0.85 else (0.82 if tint > 0.7 else 0.95)
		var tb := 0.78 if tint > 0.85 else (1.0 if tint > 0.7 else 0.95)
		(layer["pos"] as Array).append(d * STAR_SHELL)
		(layer["col"] as Array).append(Color(bright * tr, bright * 0.93, bright * tb))
	for layer: Dictionary in layers:
		var positions: Array = layer["pos"]
		var colors: Array = layer["col"]
		var quad := QuadMesh.new()
		quad.size = Vector2(float(layer["size"]), float(layer["size"]))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = positions.size()
		for i in range(positions.size()):
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
			mm.set_instance_color(i, colors[i])
		var shader := Shader.new()
		shader.code = (
			"shader_type spatial;\n"
			+ "render_mode unshaded, blend_add, depth_draw_never, cull_disabled;\n"
			+ "uniform float night_alpha = 0.0;\n"
			+ "varying vec4 star_color;\n"
			+ "void vertex() {\n"
			+ "\tstar_color = COLOR;\n"
			+ "\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(\n"
			+ "\t\tINV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],\n"
			+ "\t\tINV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\n"
			+ "}\n"
			+ "void fragment() {\n"
			+ "\tALBEDO = star_color.rgb;\n"
			+ "\tALPHA = night_alpha;\n"
			+ "}\n"
		)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = -20
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = mat
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The dome rides the camera; culling against a stale AABB
		# would blink the sky, so the layers never cull.
		instance.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
		_star_dome.add_child(instance)
		_star_materials.append({"material": mat, "max": float(layer["max"]) * 0.95})


# ---------------------------------------------------------------------------
# Procedural painters (web skyRig canvases, re-expressed as pixel
# loops with the same seeds — every client paints the same sky).
# ---------------------------------------------------------------------------

## The web's seeded LCG, exact: s = (s*1103515245 + 12345) mod 2^31.
class _Lcg:
	var _s: int
	func _init(seed_value: int) -> void:
		_s = seed_value
	func next() -> float:
		_s = (_s * 1103515245 + 12345) & 0x7fffffff
		return float(_s) / 2147483647.0


func _image_texture(size: int, pixels: PackedByteArray) -> ImageTexture:
	var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, pixels)
	return ImageTexture.create_from_image(image)


## A soft disc: solid heart, feathered rim — sun faces and glows.
func _radial_texture(color: Color) -> ImageTexture:
	var size := 128
	var pixels := PackedByteArray()
	pixels.resize(size * size * 4)
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) / size - 0.5, float(y) / size - 0.5).length() * 2.0
			var alpha := clampf(1.0 - smoothstep(0.55, 1.0, d), 0.0, 1.0)
			var i := (y * size + x) * 4
			pixels[i] = int(color.r * 255.0)
			pixels[i + 1] = int(color.g * 255.0)
			pixels[i + 2] = int(color.b * 255.0)
			pixels[i + 3] = int(alpha * 255.0)
	return _image_texture(size, pixels)


## Limb shading factor: darkens toward the rim so a flat disc
## reads as a sphere (web paintLimb, simplified to radial).
func _limb(d: float) -> float:
	return 1.0 - 0.42 * smoothstep(0.55, 1.0, d)


## The giant's face: wobbled cloud bands in the web palette, the
## great storm oval and its smaller kin, fine grain, limb shade.
func _gas_giant_texture() -> ImageTexture:
	var size := 256
	var bands: Array[Dictionary] = [
		{"y": 0.0, "c": Color(0.682, 0.741, 0.812)},
		{"y": 0.08, "c": Color(0.812, 0.863, 0.925)},
		{"y": 0.16, "c": Color(0.933, 0.89, 0.784)},
		{"y": 0.26, "c": Color(0.902, 0.737, 0.576)},
		{"y": 0.34, "c": Color(0.941, 0.906, 0.827)},
		{"y": 0.43, "c": Color(0.875, 0.635, 0.608)},
		{"y": 0.5, "c": Color(0.957, 0.918, 0.839)},
		{"y": 0.58, "c": Color(0.784, 0.831, 0.902)},
		{"y": 0.67, "c": Color(0.914, 0.812, 0.643)},
		{"y": 0.75, "c": Color(0.89, 0.698, 0.573)},
		{"y": 0.83, "c": Color(0.847, 0.886, 0.937)},
		{"y": 0.92, "c": Color(0.682, 0.741, 0.812)},
	]
	var rng := _Lcg.new(20261016)
	var pixels := PackedByteArray()
	pixels.resize(size * size * 4)
	for y in range(size):
		for x in range(size):
			var u := float(x) / size
			var v := float(y) / size
			var d := Vector2(u - 0.5, v - 0.5).length() * 2.0
			var i := (y * size + x) * 4
			if d > 1.0:
				pixels[i + 3] = 0
				continue
			# Turbulent band edges: layered sines displace the
			# sampled latitude so nothing looks ruled.
			var wob := (sin(x * 0.042) * 2.5 + sin(x * 0.104 + 1.7) * 1.3
				+ sin(x * 0.26 + 4.1) * 0.55) / size
			var lat := clampf(v + wob, 0.0, 0.999)
			var color: Color = bands[0]["c"]
			for band: Dictionary in bands:
				if lat >= float(band["y"]):
					color = band["c"]
			# The storms: rust ovals with cream rims (web coords).
			color = _storm(color, u, v, 0.63, 0.6, 0.085, 0.045)
			color = _storm(color, u, v, 0.3, 0.3, 0.04, 0.022)
			var grain := 1.0 + (rng.next() - 0.5) * 0.09
			var shade := _limb(d) * grain
			pixels[i] = int(clampf(color.r * shade, 0.0, 1.0) * 255.0)
			pixels[i + 1] = int(clampf(color.g * shade, 0.0, 1.0) * 255.0)
			pixels[i + 2] = int(clampf(color.b * shade, 0.0, 1.0) * 255.0)
			pixels[i + 3] = 255
	return _image_texture(size, pixels)


func _storm(base: Color, u: float, v: float, cx: float, cy: float,
		rx: float, ry: float) -> Color:
	var e := Vector2((u - cx) / rx, (v - cy) / ry).length()
	if e > 1.3:
		return base
	if e > 1.0:
		return base.lerp(Color(0.957, 0.918, 0.839), 0.85)
	var core := Color(0.851, 0.435, 0.263)
	var heart := Vector2((u - cx + rx * 0.18) / (rx * 0.55),
		(v - cy + ry * 0.15) / (ry * 0.5)).length()
	if heart < 1.0:
		return core.lerp(Color(0.933, 0.635, 0.4), 0.7)
	return core


## The rings: concentric warm-ice stripes with wandering
## brightness and one clean dark gap (the Cassini move). Radii
## 40..62 of the 124-wide quad, as the web geometry spans them.
func _ring_texture() -> ImageTexture:
	var size := 256
	var rng := _Lcg.new(77003)
	# Per-radius brightness/alpha, dealt once so rings are rings.
	var ring_data: Array[Vector2] = []
	for r in range(128):
		var t := clampf((float(r) - 82.0) / 45.0, 0.0, 1.0)
		var gap := t > 0.52 and t < 0.6
		var bright := 0.72 + sin(t * 40.0) * 0.14 + (rng.next() - 0.5) * 0.16
		var alpha := 0.05 if gap else 0.34 + sin(t * 22.0 + 1.0) * 0.16 + rng.next() * 0.14
		ring_data.append(Vector2(bright, alpha))
	var pixels := PackedByteArray()
	pixels.resize(size * size * 4)
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) - size / 2.0, float(y) - size / 2.0).length()
			var i := (y * size + x) * 4
			if d < 82.0 or d > 127.0:
				pixels[i + 3] = 0
				continue
			var data := ring_data[int(d)]
			pixels[i] = int(clampf((232.0 * data.x + 20.0) / 255.0, 0.0, 1.0) * 255.0)
			pixels[i + 1] = int(clampf((220.0 * data.x + 14.0) / 255.0, 0.0, 1.0) * 255.0)
			pixels[i + 2] = int(clampf(192.0 * data.x / 255.0, 0.0, 1.0) * 255.0)
			pixels[i + 3] = int(clampf(data.y, 0.0, 1.0) * 255.0)
	return _image_texture(size, pixels)


## A moon's face: tinted rocky body, mottled patches, crater
## speckle, limb shade (web makeMoonTexture).
func _moon_texture(base: Color, patch: Color, seed_value: int) -> ImageTexture:
	var size := 128
	var rng := _Lcg.new(seed_value)
	var blobs: Array[Dictionary] = []
	for n in range(46):
		blobs.append({
			"x": rng.next(), "y": rng.next(),
			"rx": (6.0 + rng.next() * 20.0) / size,
			"ry": (4.0 + rng.next() * 12.0) / size,
			"a": 0.1 + rng.next() * 0.16,
		})
	var craters: Array[Dictionary] = []
	for n in range(52):
		craters.append({
			"x": rng.next(), "y": rng.next(),
			"r": (1.0 + rng.next() * 3.6) / size,
		})
	var pixels := PackedByteArray()
	pixels.resize(size * size * 4)
	for y in range(size):
		for x in range(size):
			var u := float(x) / size
			var v := float(y) / size
			var d := Vector2(u - 0.5, v - 0.5).length() * 2.0
			var i := (y * size + x) * 4
			if d > 1.0:
				pixels[i + 3] = 0
				continue
			var color := base
			for blob: Dictionary in blobs:
				var e := Vector2((u - float(blob["x"])) / float(blob["rx"]),
					(v - float(blob["y"])) / float(blob["ry"])).length()
				if e < 1.0:
					color = color.lerp(patch, float(blob["a"]))
			for crater: Dictionary in craters:
				var cd := Vector2(u - float(crater["x"]),
					v - float(crater["y"])).length()
				if cd < float(crater["r"]):
					color = color.lerp(Color(0.078, 0.086, 0.118), 0.35)
			var shade := _limb(d)
			pixels[i] = int(clampf(color.r * shade, 0.0, 1.0) * 255.0)
			pixels[i + 1] = int(clampf(color.g * shade, 0.0, 1.0) * 255.0)
			pixels[i + 2] = int(clampf(color.b * shade, 0.0, 1.0) * 255.0)
			pixels[i + 3] = 255
	return _image_texture(size, pixels)
