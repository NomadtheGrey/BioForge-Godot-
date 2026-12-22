class_name BioForgeWeatherField
extends Node3D
## Visible weather + pollen (Adam, 2026-12-22: "Ya let's
## fix that. And the pollen if it's missing also").
##
## The country already knew its weather — world_gen
## weather_at() resolved rain / snow / ash / Skyfall
## uprain per zone and gated species and Asks Back
## events — but nothing rendered it, and the web build's
## ambient air (botanical pollen/spore motes plus the
## per-family mote field) never came over either. This
## module is those three fields, ported with the web
## numbers verbatim:
##
## - WEATHER (threeEngine setWeather/updateWeather):
##   one 750-particle field in a 56x26x56 box riding
##   the camera's x/z, wrapping locally so the sky
##   never runs out. Rain and uprain draw as streaks,
##   snow and ash as soft motes; velocity is the
##   mode's signature (rain -23, uprain +8.5, snow
##   -1.7, ash -2.8, all jittered per particle, rain
##   leaning slightly west). Hidden indoors.
## - POLLEN (threeEngine buildSporeSystem): 450
##   botanical pollen/spore motes in four colours,
##   additive, gentle sinusoidal drift, throttled to
##   ~15 Hz as the web throttled it. One deliberate
##   divergence: the web field sat in a box around the
##   world ORIGIN, so pollen vanished once Jonah left
##   spawn country; here the box rides the camera like
##   the other two fields, which is plainly what the
##   drift was for.
## - FAMILY MOTES (world/moteField.ts): the air takes
##   the land's character — ember sparks rise, fungal
##   glow-spores brighten after dark, meadow fluff is
##   a dawn thing. Spec table verbatim, presence
##   formula verbatim. Ambience, not weather: a zone
##   can wear both at once.
##
## Shape: data rows, not branches (the weather field's
## own lesson). Rendering is three MultiMesh billboard
## layers with a small shader (the star dome's pattern
## in sky.gd); positions update on CPU exactly as the
## web updated its Points buffers — 1,950 particles
## worst case, trivial. Seeds are deterministic (the
## web used Math.random) so every client stands in
## the same rain. Numbers are the web's; Adam's eye
## on his laptop owns any re-tuning, DRAFT until then.
##
## Main owns the wiring: setup(camera, sky) once, then
## set_country(mode, intensity, family) on zone change
## and set_indoors() for instances. The sky is read
## for phase/dayness and its cavern/ruin flags, never
## written — sky.gd stays the one environment writer.

const WEATHER_COUNT := 750
const POLLEN_COUNT := 450
const MOTE_COUNT := 750
const BOX_W := 56.0
const BOX_H := 26.0
# Pollen box (web buildSporeSystem): 84 wide, low air.
const POLLEN_BOX_W := 84.0
const POLLEN_Y_MIN := 0.6
const POLLEN_Y_MAX := 7.5
const POLLEN_TICK_SECONDS := 1.0 / 15.0

## Weather rows (threeEngine setWeather material
## character + updateWeather velocity), verbatim.
## size is the web PointsMaterial size, read here as
## the billboard quad's world size — DRAFT translation,
## same bargain the star layers made.
const WEATHER_SPECS := {
	"rain": {
		"color": Color(0.616, 0.722, 0.851), # 0x9db8d9
		"size": 1.15, "opacity": 0.55, "vy": -23.0,
		"streak": true, "sway": 0.0, "lean": -1.6,
	},
	"uprain": {
		"color": Color(0.647, 0.953, 0.988), # 0xa5f3fc
		"size": 1.05, "opacity": 0.6, "vy": 8.5,
		"streak": true, "sway": 0.0, "lean": -1.6,
	},
	"snow": {
		"color": Color(1.0, 1.0, 1.0),
		"size": 0.34, "opacity": 0.9, "vy": -1.7,
		"streak": false, "sway": 0.55, "lean": 0.0,
	},
	"ash": {
		"color": Color(0.722, 0.690, 0.643), # 0xb8b0a4
		"size": 0.3, "opacity": 0.7, "vy": -2.8,
		"streak": false, "sway": 0.55, "lean": 0.0,
	},
}

## Family mote rows (moteField.ts MOTE_SPECS),
## verbatim: colour, density aloft, size, rise,
## sway amplitude/speed, twinkle, dawn boost, night
## glow, day presence.
const MOTE_SPECS := {
	"meadow": {"color": Color(0.961, 0.941, 0.847),
		"density": 0.34, "size": 0.16, "rise": -0.05,
		"sway_amp": 0.9, "sway_speed": 0.25,
		"twinkle": 0.15, "dawn_boost": 0.9,
		"night_glow": 0.4, "day_presence": 1.0},
	"wetland": {"color": Color(0.847, 0.925, 0.925),
		"density": 0.4, "size": 0.2, "rise": 0.02,
		"sway_amp": 0.6, "sway_speed": 0.18,
		"twinkle": 0.1, "dawn_boost": 0.3,
		"night_glow": 0.6, "day_presence": 0.9},
	"fungal": {"color": Color(0.624, 0.910, 0.753),
		"density": 0.52, "size": 0.19, "rise": 0.03,
		"sway_amp": 0.5, "sway_speed": 0.15,
		"twinkle": 0.35, "dawn_boost": 0.0,
		"night_glow": 1.6, "day_presence": 0.35},
	"ember": {"color": Color(1.0, 0.627, 0.314),
		"density": 0.46, "size": 0.15, "rise": 0.55,
		"sway_amp": 0.7, "sway_speed": 0.5,
		"twinkle": 0.7, "dawn_boost": 0.0,
		"night_glow": 1.1, "day_presence": 0.9},
	"saltglass": {"color": Color(1.0, 1.0, 1.0),
		"density": 0.38, "size": 0.13, "rise": -0.01,
		"sway_amp": 0.25, "sway_speed": 0.1,
		"twinkle": 0.95, "dawn_boost": 0.2,
		"night_glow": 0.9, "day_presence": 1.0},
	"frost": {"color": Color(0.863, 0.937, 1.0),
		"density": 0.42, "size": 0.14, "rise": -0.08,
		"sway_amp": 0.5, "sway_speed": 0.22,
		"twinkle": 0.6, "dawn_boost": 0.1,
		"night_glow": 0.8, "day_presence": 1.0},
	"rootwood": {"color": Color(0.910, 0.784, 0.565),
		"density": 0.36, "size": 0.17, "rise": -0.12,
		"sway_amp": 0.8, "sway_speed": 0.2,
		"twinkle": 0.12, "dawn_boost": 0.4,
		"night_glow": 0.35, "day_presence": 1.0},
	"precursor": {"color": Color(0.659, 0.910, 1.0),
		"density": 0.3, "size": 0.14, "rise": 0.1,
		"sway_amp": 0.3, "sway_speed": 0.12,
		"twinkle": 0.5, "dawn_boost": 0.0,
		"night_glow": 1.3, "day_presence": 0.5},
	"bone": {"color": Color(0.812, 0.784, 0.729),
		"density": 0.3, "size": 0.21, "rise": -0.06,
		"sway_amp": 0.7, "sway_speed": 0.16,
		"twinkle": 0.08, "dawn_boost": 0.0,
		"night_glow": 0.5, "day_presence": 0.95},
	"storm": {"color": Color(0.847, 0.800, 1.0),
		"density": 0.44, "size": 0.14, "rise": 0.18,
		"sway_amp": 1.1, "sway_speed": 0.65,
		"twinkle": 0.8, "dawn_boost": 0.0,
		"night_glow": 1.25, "day_presence": 0.7},
	"living": {"color": Color(1.0, 0.784, 0.847),
		"density": 0.4, "size": 0.18, "rise": 0.06,
		"sway_amp": 0.55, "sway_speed": 0.14,
		"twinkle": 0.3, "dawn_boost": 0.2,
		"night_glow": 1.2, "day_presence": 0.6},
}

## Pollen colours (buildSporeSystem), verbatim.
const POLLEN_COLORS: Array[Color] = [
	Color(0.024, 0.714, 0.831), # 0x06b6d4
	Color(0.659, 0.333, 0.969), # 0xa855f7
	Color(0.961, 0.620, 0.043), # 0xf59e0b
	Color(0.063, 0.725, 0.506), # 0x10b981
]
const POLLEN_SIZE := 0.28
const POLLEN_OPACITY := 0.75

var _camera: Camera3D
var _sky: BioForgeSky
var _mode := "none"
var _intensity := 0.0
var _family := ""
var _indoors := false
var _elapsed := 0.0
var _pollen_accum := 0.0
var _built := false

var _weather_node: MultiMeshInstance3D
var _weather_mesh: MultiMesh
var _weather_mat: ShaderMaterial
var _weather_pos := PackedVector3Array()
var _weather_seed := PackedFloat32Array()

var _pollen_node: MultiMeshInstance3D
var _pollen_mesh: MultiMesh
var _pollen_pos := PackedVector3Array()

var _mote_node: MultiMeshInstance3D
var _mote_mesh: MultiMesh
var _mote_mat: ShaderMaterial
var _mote_pos := PackedVector3Array()
var _mote_seed := PackedFloat32Array()

var _dot_texture: Texture2D
var _streak_texture: Texture2D


## The weather row for a mode; empty for "none" and
## for anything the country does not deal.
static func weather_spec(mode: String) -> Dictionary:
	return WEATHER_SPECS.get(mode, {})


## The family mote row; unknown country gets quiet
## meadow air, thin (web MOTE_FALLBACK).
static func mote_spec(family: String) -> Dictionary:
	if MOTE_SPECS.has(family):
		return MOTE_SPECS[family]
	var fallback: Dictionary = (MOTE_SPECS["meadow"]
		as Dictionary).duplicate()
	fallback["density"] = 0.2
	return fallback


## How present the motes are at a moment (web
## motePresenceAt, verbatim): day/night blend of the
## spec's two presences plus the dawn band's boost,
## a smooth bump centred on sunrise (cycle 0.25).
static func mote_presence_at(spec: Dictionary,
		cycle: float, night_f: float) -> float:
	var base := float(spec["day_presence"]) \
		* (1.0 - night_f) \
		+ float(spec["night_glow"]) * night_f
	var d := absf(fposmod(cycle - 0.25 + 1.5, 1.0) - 0.5)
	var dawn := maxf(0.0, 1.0 - d / 0.07)
	return minf(1.6, base * (1.0
		+ float(spec["dawn_boost"]) * dawn * dawn))


func setup(camera: Camera3D, sky: BioForgeSky) -> void:
	_camera = camera
	_sky = sky
	_build()
	_refresh_visibility()


## The zone's sky and family changed (main, on zone
## change): mode + intensity from world_gen
## weather_sky_at, family from zone_info.
func set_country(mode: String, intensity: float,
		family: String) -> void:
	_build()
	_mode = mode
	_intensity = intensity
	_family = family
	var spec := weather_spec(mode)
	if not spec.is_empty():
		_weather_mat.set_shader_parameter("tint",
			spec["color"])
		_weather_mat.set_shader_parameter("alpha",
			float(spec["opacity"]))
		_weather_mat.set_shader_parameter("quad_size",
			Vector2(float(spec["size"]),
				float(spec["size"])))
		_weather_mat.set_shader_parameter("sprite",
			_streak_texture if bool(spec["streak"])
			else _dot_texture)
		_weather_mesh.visible_instance_count = clampi(
			int(round(float(WEATHER_COUNT) * intensity)),
			0, WEATHER_COUNT)
	var mote := mote_spec(family)
	_mote_mat.set_shader_parameter("tint", mote["color"])
	_mote_mat.set_shader_parameter("quad_size",
		Vector2(float(mote["size"]), float(mote["size"])))
	_mote_mesh.visible_instance_count = int(round(
		float(MOTE_COUNT) * float(mote["density"])))
	_refresh_visibility()


## Instances (cavern, ruin, tunnel) have no sky to
## fall from; main sets this from in_instance().
func set_indoors(indoors: bool) -> void:
	_indoors = indoors
	_refresh_visibility()


func weather_mode() -> String:
	return _mode


func weather_visible_count() -> int:
	if _weather_mesh == null or not _weather_node.visible:
		return 0
	return _weather_mesh.visible_instance_count


func pollen_visible() -> bool:
	return _pollen_node != null and _pollen_node.visible


func mote_family() -> String:
	return _family


func mote_active_count() -> int:
	if _mote_mesh == null or not _mote_node.visible:
		return 0
	return _mote_mesh.visible_instance_count


## Local particle position, for the driven test.
func weather_position(index: int) -> Vector3:
	return _weather_pos[index]


func pollen_position(index: int) -> Vector3:
	return _pollen_pos[index]


func _process(delta: float) -> void:
	tick(delta)


## One frame of air. Public so the driven test can
## step the fields without a running clock.
func tick(delta: float) -> void:
	_build()
	if _camera == null:
		return
	_elapsed += delta
	_refresh_visibility()
	var cam := _camera.global_position
	if _weather_node.visible:
		# The field rides the camera's x/z at ground
		# datum (web weatherGroup y = 0); local wrapping
		# keeps the sky endless.
		_weather_node.global_position = Vector3(
			cam.x, 0.0, cam.z)
		_tick_weather(delta)
	if _pollen_node.visible:
		# Low air around the eye: box base a step below
		# eye height so motes drift through the view,
		# not only under it.
		_pollen_node.global_position = Vector3(
			cam.x, cam.y - 1.6, cam.z)
		_pollen_accum += delta
		if _pollen_accum >= POLLEN_TICK_SECONDS:
			_tick_pollen(_pollen_accum)
			_pollen_accum = 0.0
	if _mote_node.visible:
		# Web MoteField rides camPos.y - 6.
		_mote_node.global_position = Vector3(
			cam.x, cam.y - 6.0, cam.z)
		_tick_motes(delta)


func _is_indoors() -> bool:
	if _indoors:
		return true
	if _sky == null:
		return false
	return _sky.in_cavern_dark() or _sky.in_ruin_gloom()


func _refresh_visibility() -> void:
	if not _built:
		return
	var indoors := _is_indoors()
	_weather_node.visible = not indoors \
		and not weather_spec(_mode).is_empty()
	_pollen_node.visible = not indoors
	_mote_node.visible = not indoors


func _tick_weather(delta: float) -> void:
	var spec := weather_spec(_mode)
	if spec.is_empty():
		return
	var vy := float(spec["vy"])
	var sway := float(spec["sway"])
	var lean := float(spec["lean"])
	for i in range(WEATHER_COUNT):
		var jitter := 0.7 + _weather_seed[i] * 0.6
		var p := _weather_pos[i]
		p.y += vy * jitter * delta
		if sway > 0.0:
			p.x += sin(_elapsed * 0.9 + float(i) * 1.7) \
				* sway * delta
			p.z += cos(_elapsed * 0.7 + float(i) * 1.3) \
				* sway * delta
		if lean != 0.0:
			p.x += lean * delta
		p = _wrap_box(p, BOX_W, BOX_H)
		_weather_pos[i] = p
		_weather_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, p))


func _tick_pollen(delta: float) -> void:
	for i in range(POLLEN_COUNT):
		var p := _pollen_pos[i]
		# Gentle floating drift (web formulas verbatim).
		p.x += cos(_elapsed * 0.35 + float(i) * 0.4) \
			* 0.35 * delta
		p.y += sin(_elapsed * 0.5 + float(i) * 0.6) \
			* 0.25 * delta
		p.z += sin(_elapsed * 0.25 + float(i) * 0.3) \
			* 0.35 * delta
		var half := POLLEN_BOX_W * 0.5
		if p.x > half:
			p.x = -half
		if p.x < -half:
			p.x = half
		if p.y > POLLEN_Y_MAX:
			p.y = 0.8
		if p.y < POLLEN_Y_MIN:
			p.y = 7.2
		if p.z > half:
			p.z = -half
		if p.z < -half:
			p.z = half
		_pollen_pos[i] = p
		_pollen_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, p))


func _tick_motes(delta: float) -> void:
	var spec := mote_spec(_family)
	var cycle := 0.35
	var night_f := 0.0
	if _sky != null:
		cycle = _sky.phase
		night_f = clampf(1.0 - _sky.dayness(), 0.0, 1.0)
	var presence := mote_presence_at(spec, cycle, night_f)
	var pulse := 1.0 - float(spec["twinkle"]) * 0.35 \
		* (0.5 + 0.5 * sin(_elapsed * 2.1))
	_mote_mat.set_shader_parameter("alpha",
		minf(1.0, 0.34 * presence * pulse
			+ 0.08 * presence))
	var active := _mote_mesh.visible_instance_count
	for i in range(active):
		var seed := _mote_seed[i]
		var p := _mote_pos[i]
		p.y += float(spec["rise"]) * delta \
			* (0.6 + seed * 0.8)
		p.x += sin(_elapsed * float(spec["sway_speed"])
			+ seed * 17.0) \
			* float(spec["sway_amp"]) * delta
		p.z += cos(_elapsed * float(spec["sway_speed"])
			* 0.83 + seed * 23.0) \
			* float(spec["sway_amp"]) * delta
		p = _wrap_box(p, BOX_W, BOX_H)
		_mote_pos[i] = p
		_mote_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, p))


## Local wrapping inside a camera-centred box (web
## pattern, all three fields): the air never ends.
func _wrap_box(p: Vector3, width: float,
		height: float) -> Vector3:
	var half := width * 0.5
	if p.y < 0.0:
		p.y += height
	if p.y > height:
		p.y -= height
	if p.x > half:
		p.x -= width
	if p.x < -half:
		p.x += width
	if p.z > half:
		p.z -= width
	if p.z < -half:
		p.z += width
	return p


# ---------------------------------------------------------------------------
# Construction: three billboard MultiMesh layers, procedural
# sprites, no image assets (the web painters' own rule).
# ---------------------------------------------------------------------------

func _build() -> void:
	if _built:
		return
	_built = true
	_dot_texture = _radial_texture()
	_streak_texture = _streak_texture_image()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222

	_weather_pos.resize(WEATHER_COUNT)
	_weather_seed.resize(WEATHER_COUNT)
	for i in range(WEATHER_COUNT):
		_weather_pos[i] = Vector3(
			(rng.randf() - 0.5) * BOX_W,
			rng.randf() * BOX_H,
			(rng.randf() - 0.5) * BOX_W)
		_weather_seed[i] = rng.randf()
	var weather_layer := _make_layer(WEATHER_COUNT,
		_dot_texture, false, -8)
	_weather_node = weather_layer["node"]
	_weather_mesh = weather_layer["mesh"]
	_weather_mat = weather_layer["material"]
	_weather_node.name = "WeatherField"
	for i in range(WEATHER_COUNT):
		_weather_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, _weather_pos[i]))
		_weather_mesh.set_instance_color(i, Color.WHITE)
	add_child(_weather_node)

	_pollen_pos.resize(POLLEN_COUNT)
	for i in range(POLLEN_COUNT):
		_pollen_pos[i] = Vector3(
			(rng.randf() - 0.5) * 80.0,
			rng.randf() * 8.0 + 0.5,
			(rng.randf() - 0.5) * 80.0)
	var pollen_layer := _make_layer(POLLEN_COUNT,
		_dot_texture, true, -8)
	_pollen_node = pollen_layer["node"]
	_pollen_mesh = pollen_layer["mesh"]
	var pollen_mat: ShaderMaterial = \
		pollen_layer["material"]
	pollen_mat.set_shader_parameter("tint", Color.WHITE)
	pollen_mat.set_shader_parameter("alpha",
		POLLEN_OPACITY)
	pollen_mat.set_shader_parameter("quad_size",
		Vector2(POLLEN_SIZE, POLLEN_SIZE))
	_pollen_node.name = "PollenField"
	for i in range(POLLEN_COUNT):
		_pollen_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, _pollen_pos[i]))
		_pollen_mesh.set_instance_color(i,
			POLLEN_COLORS[rng.randi_range(0,
				POLLEN_COLORS.size() - 1)])
	add_child(_pollen_node)

	_mote_pos.resize(MOTE_COUNT)
	_mote_seed.resize(MOTE_COUNT)
	for i in range(MOTE_COUNT):
		_mote_pos[i] = Vector3(
			(rng.randf() - 0.5) * BOX_W,
			rng.randf() * BOX_H,
			(rng.randf() - 0.5) * BOX_W)
		_mote_seed[i] = rng.randf()
	var mote_layer := _make_layer(MOTE_COUNT,
		_dot_texture, true, -9)
	_mote_node = mote_layer["node"]
	_mote_mesh = mote_layer["mesh"]
	_mote_mat = mote_layer["material"]
	_mote_node.name = "FamilyMotes"
	for i in range(MOTE_COUNT):
		_mote_mesh.set_instance_transform(i,
			Transform3D(Basis.IDENTITY, _mote_pos[i]))
		_mote_mesh.set_instance_color(i, Color.WHITE)
	add_child(_mote_node)
	_refresh_visibility()


## One billboard layer: unit quad scaled by the
## quad_size uniform, instance colour multiplied by
## the tint uniform, depth-tested but never depth-
## writing (web depthWrite false) so particles sort
## against the world without occluding each other.
func _make_layer(count: int, sprite: Texture2D,
		additive: bool, priority: int) -> Dictionary:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = quad
	mesh.instance_count = count
	var blend := "blend_add" if additive else "blend_mix"
	var shader := Shader.new()
	shader.code = (
		"shader_type spatial;\n"
		+ "render_mode unshaded, " + blend
		+ ", depth_draw_never, cull_disabled;\n"
		+ "uniform sampler2D sprite;\n"
		+ "uniform vec4 tint = vec4(1.0);\n"
		+ "uniform float alpha = 0.6;\n"
		+ "uniform vec2 quad_size = vec2(0.3);\n"
		+ "varying vec4 instance_color;\n"
		+ "void vertex() {\n"
		+ "\tinstance_color = COLOR;\n"
		+ "\tvec3 local = vec3(VERTEX.xy * quad_size,"
		+ " 0.0);\n"
		+ "\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(\n"
		+ "\t\tINV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],\n"
		+ "\t\tINV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\n"
		+ "\tVERTEX = local;\n"
		+ "}\n"
		+ "void fragment() {\n"
		+ "\tvec4 tex = texture(sprite, UV);\n"
		+ "\tALBEDO = tint.rgb * instance_color.rgb;\n"
		+ "\tALPHA = tex.a * alpha * instance_color.a;\n"
		+ "}\n"
	)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = priority
	mat.set_shader_parameter("sprite", sprite)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.material_override = mat
	node.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The layers ride the camera; culling against a
	# stale AABB would blink the air, so they never
	# cull (the star dome's bargain).
	node.custom_aabb = AABB(Vector3(-64, -64, -64),
		Vector3(128, 128, 128))
	return {"node": node, "mesh": mesh, "material": mat}


## Soft round mote sprite (web makeGlowTexture /
## makeMoteTexture): white core fading to nothing.
func _radial_texture() -> Texture2D:
	var size := 64
	var image := Image.create(size, size, false,
		Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var d := Vector2(
				(float(x) + 0.5) / float(size) - 0.5,
				(float(y) + 0.5) / float(size) - 0.5
			).length() * 2.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y,
				Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(image)


## Weather streak sprite (web makeStreakTexture): a
## thin vertical gradient — falling water drawn as
## lines, not dots.
func _streak_texture_image() -> Texture2D:
	var image := Image.create(16, 64, false,
		Image.FORMAT_RGBA8)
	for y in range(64):
		var t := (float(y) + 0.5) / 64.0
		var a := 0.9 * (1.0 - absf(t - 0.5) * 2.0)
		for x in range(16):
			var inside := x >= 6 and x < 10
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0,
				a if inside else 0.0))
	return ImageTexture.create_from_image(image)
