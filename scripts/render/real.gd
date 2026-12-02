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
## metal (0..1), sharp (triplanar blend sharpness)
static func mat(id: String, opts := {}) -> StandardMaterial3D:
	var key := id + "|" + str(opts) + "|" + str(_hq())
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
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
