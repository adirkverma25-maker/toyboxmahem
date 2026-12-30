extends MeshInstance3D
## The farm pond's mirror. A second camera sits under the water, upside down, and photographs what stands above it.
## It costs a second look at the scene, so it only runs on High and Ultra, close by and with the pond in view.
const NEAR := 34.0

var view: SubViewport
var cam: Camera3D
var mat: ShaderMaterial

func setup(water: ShaderMaterial) -> void:
	mat = water

func _process(_dt: float) -> void:
	var main := get_viewport().get_camera_3d()
	var on := false
	if main and str(Settings.get_v("quality")) in ["high", "ultra"]:
		var at := main.global_position
		on = at.y > global_position.y + 0.05 and at.distance_to(global_position) < NEAR and (
			main.is_position_in_frustum(global_position) or at.distance_to(global_position) < 11.0)
	if on and view == null:
		view = SubViewport.new()
		view.positional_shadow_atlas_size = 0
		cam = Camera3D.new()
		cam.far = 170.0
		view.add_child(cam)
		add_child(view)
		mat.set_shader_parameter("mirror", view.get_texture())
	mat.set_shader_parameter("real", 1.0 if on else 0.0)
	if view == null:
		return
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var size := Vector2i(get_viewport().get_visible_rect().size * 0.5)
	if view.size != size:
		view.size = size
	var b := main.global_basis
	var o := main.global_position
	var flip := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	# mirrored left to right as well, to stay a rotation; the shader turns the picture back
	cam.global_transform = Transform3D(Basis(-flip.call(b.x), flip.call(b.y), flip.call(b.z)), Vector3(o.x, 2.0 * global_position.y - o.y, o.z))
	cam.fov = main.fov
	cam.near = main.near
	cam.keep_aspect = main.keep_aspect
