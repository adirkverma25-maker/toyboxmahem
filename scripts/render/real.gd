class_name Real
## Real-world materials from CC0 photo-scanned texture sets (Poly Haven, 1K) in assets/textures/<id>/:
## <id>_diff.jpg (albedo), <id>_nor.jpg (OpenGL normal), <id>_rough.jpg (roughness), and for tintable sets
## <id>_grey.jpg (greyscale albedo, normalised so a tint gives that colour). Fetched by tools/fetch_textures.py.
## Plan: docs/superpowers/specs/2026-12-01-v2-overhaul.md.
##
## mat(): world-space triplanar mapping, so procedural boxes need no UVs. `scale` = metres one repeat covers.
## surface(): keeps a drawn design (rug, wallpaper, labelled box) on its own UVs and lays the scan's relief and
## roughness over it in world space (detail layer on UV2, triplanar).

static var _tex := {}
static var _mats := {}
static var _white: Texture2D
static var _clear: Texture2D


static func tex(id: String, kind: String) -> Texture2D:
	var k := id + "|" + kind
	if not _tex.has(k):
		var p := "res://assets/textures/%s/%s_%s.jpg" % [id, id, kind]
		_tex[k] = load(p) if ResourceLoader.exists(p) else null
	return _tex[k]


## Low quality: albedo only (no relief / roughness maps).
static func _hq() -> bool:
	return str(Settings.get_v("quality")) != "low"


## A real material. opts: tint (colour, multiplies; with grey=true the scan takes exactly that hue), grey (use the
## greyscale albedo), scale (metres per repeat, default 4), rough (multiplier, default 1), normal (strength, default 1),
## metal (0..1), sharp (triplanar blend sharpness), vc (static batching: every tint of this scan shares one mesh,
## the tint moves to vertex colours like Mats.plastic), chunk (debris colour when it breaks, default the tint)
static func mat(id: String, opts := {}) -> StandardMaterial3D:
	var key := id + "|" + str(opts) + "|" + str(_hq())
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	if opts.get("vc", false):
		var o2: Dictionary = opts.duplicate()
		o2.erase("tint")
		o2.erase("chunk")
		m.set_meta("vc_key", "real|" + id + "|" + str(o2) + "|" + str(_hq()))
	if opts.has("chunk"):
		m.set_meta("chunk", U.col(opts.chunk))
	var grey: bool = opts.get("grey", false)
	m.albedo_texture = tex(id, "grey" if grey else "diff")
	m.albedo_color = U.col(opts.get("tint", "#ffffff"))
	m.metallic = float(opts.get("metal", 0.0))
	m.roughness = float(opts.get("rough", 1.0))
	if _hq():
		var n := tex(id, "nor")
		if n:
			m.normal_enabled = true
			m.normal_texture = n
			m.normal_scale = float(opts.get("normal", 1.0))
		var r := tex(id, "rough")
		if r:
			m.roughness_texture = r
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var s := float(opts.get("scale", 4.0))
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / s
	m.uv1_triplanar_sharpness = float(opts.get("sharp", 4.0))
	_mats[key] = m
	return m


## Keep `base` (with its drawn albedo on its own UVs) and lay scan `id`'s relief + roughness over it in world space.
static func surface(base: StandardMaterial3D, id: String, scale := 2.0, strength := 0.8, rough := -1.0) -> StandardMaterial3D:
	if not _hq():
		return base
	var n := tex(id, "nor")
	if n == null:
		return base
	if _white == null:
		var wi := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		wi.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(wi)
		var ci := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		ci.fill(Color(1, 1, 1, 0))
		_clear = ImageTexture.create_from_image(ci)
	base.detail_enabled = true
	base.detail_mask = _white
	base.detail_albedo = _clear
	base.detail_normal = n
	base.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	base.uv2_triplanar = true
	base.uv2_world_triplanar = true
	base.uv2_scale = Vector3.ONE / scale
	base.normal_scale = strength
	if rough >= 0:
		base.roughness = rough
	return base


static var _ground_shaders := {}

## The ground of a tabletop map: `paint` is the drawn board (colours, road markings, patterns) and `splat` the same
## layout drawn in pure channels: red / green / blue pixels take real scan layers[0] / [1] / [2]
## ({id, scale (m per repeat), tint}), black pixels keep the paint. Both cover `rect` (x0, z0, width, depth) in world
## space. Low quality: the paint alone. The mesh must lie flat in world space (normal +y, no node rotation).
## terrain: the mesh has hills (real vertex normals, tangents follow the slope; UVs must map the paint).
static func ground(paint: Texture2D, splat: Texture2D, layers: Array, rect: Rect2, paint_rough := 0.85, terrain := false) -> Material:
	var lean := not _hq()  # Low: the scans, without their relief
	var skey := "%s|%s" % [terrain, lean]
	if not _ground_shaders.has(skey):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D a0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n0 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n1 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r0 : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r1 : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r2 : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint0 : source_color = vec3(1.0);
uniform vec3 tint1 : source_color = vec3(1.0);
uniform vec3 tint2 : source_color = vec3(1.0);
uniform vec3 scales = vec3(4.0);
uniform vec4 board = vec4(-34.0, -34.0, 68.0, 68.0);
uniform float paint_rough = 0.85;
uniform sampler2D spots : filter_linear_mipmap, repeat_enable;
uniform float ragged = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX_BODY
}

void fragment() {
	vec2 ub = (wpos.xz - board.xy) / board.zw;
	vec2 wob = texture(spots, wpos.xz * .021).rg;
	ub += (vec2(texture(spots, wpos.xz * .31).r, texture(spots, wpos.zx * .31 + .4).r) - .5) * ragged;  // nothing grown has a ruled edge
	vec3 pc = texture(paint, ub).rgb;
	vec3 w = texture(splat, ub).rgb;
	float s = w.r + w.g + w.b;
	if (s > 1.0) { w /= s; s = 1.0; }
	vec2 u0 = wpos.xz / scales.x;
	vec2 u1 = wpos.xz / scales.y;
	vec2 u2 = wpos.xz / scales.z;
	vec3 grown = mix(texture(a2, u2).rgb, texture(a2, u2.yx * .43 + .3).rgb, smoothstep(.35, .65, wob.r)) * tint2;
	grown *= mix(vec3(.74, .80, .70), vec3(1.22, 1.10, .86), smoothstep(.30, .70, wob.r));  // dry and lush patches
	ALBEDO = pc * (1.0 - s) + texture(a0, u0).rgb * tint0 * w.r + texture(a1, u1).rgb * tint1 * w.g + grown * w.b;
	ALBEDO *= .90 + .20 * texture(spots, wpos.xz * .083).r;
	ROUGHNESS = paint_rough * (1.0 - s) + texture(r0, u0).r * w.r + texture(r1, u1).r * w.g + texture(r2, u2).r * w.b;
	NORMAL_MAP = vec3(0.5, 0.5, 1.0) * (1.0 - s) + texture(n0, u0).rgb * w.r + texture(n1, u1).rgb * w.g + texture(n2, u2).rgb * w.b;
}
""".replace("VERTEX_BODY", "TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x); BINORMAL = cross(NORMAL, TANGENT);" if terrain
			else "NORMAL = vec3(0.0, 1.0, 0.0); TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0);")
		if lean:
			var at := sh.code.find("	ROUGHNESS =")
			sh.code = sh.code.substr(0, at) + "	ROUGHNESS = paint_rough;\n	SPECULAR = 0.2;\n}\n"
		_ground_shaders[skey] = sh
	var m := ShaderMaterial.new()
	m.shader = _ground_shaders[skey]
	m.set_shader_parameter("spots", Nature.tex("noise.png"))
	m.set_shader_parameter("ragged", 0.022 if terrain else 0.0)
	m.set_shader_parameter("paint", paint)
	m.set_shader_parameter("splat", splat)
	m.set_shader_parameter("board", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	m.set_shader_parameter("paint_rough", paint_rough)
	var sc := Vector3.ONE * 4.0
	for i in 3:
		var l: Dictionary = layers[i]
		m.set_shader_parameter("a%d" % i, tex(l.id, "diff"))
		if not lean:
			m.set_shader_parameter("n%d" % i, tex(l.id, "nor"))
			m.set_shader_parameter("r%d" % i, tex(l.id, "rough"))
		m.set_shader_parameter("tint%d" % i, U.col(l.get("tint", "#ffffff")))
		sc[i] = float(l.get("scale", 4.0))
	m.set_shader_parameter("scales", sc)
	return m


## A flat ground mesh over `rect` at height y, laid out in world space (what ground() expects).
static func ground_mesh(rect: Rect2, y: float, mat: Material) -> MeshInstance3D:
	var g := Geo.plane(rect.size.x, rect.size.y, 8, 8).rotate_basis(Basis(Vector3.RIGHT, -PI / 2))
	var mi := g.mesh_instance(mat, Vector3(rect.position.x + rect.size.x / 2, y, rect.position.y + rect.size.y / 2), Basis(), false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
