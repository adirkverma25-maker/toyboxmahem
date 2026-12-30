class_name Renderer
extends Node
## World + viewmodel rendering and quality tiers (port of src/render/Renderer.ts).
##  low    - no shadows, no post FX, reduced resolution, albedo-only textures (Real)
##  medium - soft shadows, bloom, 2x MSAA, real relief maps
##  high   - sharper soft shadows, ambient occlusion, 4x MSAA
##  ultra  - + bounce light (SSIL), global illumination (SDFGI), a touch of volumetric fog
## The viewmodel renders in its own World3D (SubViewport layered over the game view) so it never clips.

var world := Node3D.new()
var camera := Camera3D.new()
var env := WorldEnvironment.new()
var cam_attr := CameraAttributesPractical.new()
var vm_layer := CanvasLayer.new()
var vm_container := SubViewportContainer.new()
var vm_viewport := SubViewport.new()
var vm_camera := Camera3D.new()
var vm_root := Node3D.new()
var quality := "high"
var menu_blur := false
var motion_blur := false
var sun: DirectionalLight3D = null
var vm_env: Environment  # the held weapon has a world of its own
var point_lights: Array = []


func _init() -> void:
	name = "Renderer"
	world.name = "World"
	camera.fov = 90
	camera.near = 0.05
	camera.far = 400
	camera.attributes = cam_attr
	world.add_child(camera)
	world.add_child(env)
	# viewmodel world: its own scene, lights and camera (fov 62, near 0.01)
	vm_layer.layer = 1
	vm_container.stretch = true
	vm_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vm_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vm_viewport.own_world_3d = true
	vm_viewport.transparent_bg = true
	vm_viewport.handle_input_locally = false
	vm_container.add_child(vm_viewport)
	vm_layer.add_child(vm_container)
	vm_camera.fov = 62
	vm_camera.near = 0.01
	vm_camera.far = 10
	vm_viewport.add_child(vm_camera)
	vm_viewport.add_child(vm_root)
	var vm_world := WorldEnvironment.new()
	vm_world.environment = Lighting.environment({"background": "#000000", "fog": ["#000000", 1000.0, 2000.0], "exposure": 0.98, "hemi": ["#fff1dc", "#7a5a40", 1.6]})
	vm_world.environment.background_mode = Environment.BG_CLEAR_COLOR
	vm_world.environment.fog_enabled = false
	vm_world.environment.glow_enabled = false
	vm_viewport.add_child(vm_world)
	vm_env = vm_world.environment
	var key := DirectionalLight3D.new()
	key.light_color = U.col("#ffe2b8")
	key.light_energy = 2.4 * Lighting.SUN_SCALE
	vm_viewport.add_child(key)
	key.look_at_from_position(Vector3(-1, 2, 1.5), Vector3.ZERO, Vector3.UP)
	var rim := DirectionalLight3D.new()
	rim.light_color = U.col("#b8d8ff")
	rim.light_energy = 1.2 * Lighting.SUN_SCALE
	vm_viewport.add_child(rim)
	rim.look_at_from_position(Vector3(1.5, 0.5, -1), Vector3.ZERO, Vector3.UP)


func attach(parent: Node) -> void:
	parent.add_child(self)
	parent.add_child(world)
	parent.add_child(vm_layer)
	camera.make_current()


func set_sky(sky: Dictionary) -> void:
	env.environment = Lighting.environment(sky)
	env.environment.tonemap_exposure = sky.exposure
	set_quality(quality)


func set_quality(q: String) -> void:
	quality = q
	var vp := get_viewport()
	var e := env.environment
	var hi := q == "high" or q == "ultra"
	var ultra := q == "ultra"
	vp.msaa_3d = Viewport.MSAA_4X if hi else (Viewport.MSAA_2X if q == "medium" else Viewport.MSAA_DISABLED)
	vm_viewport.msaa_3d = vp.msaa_3d
	vp.scaling_3d_scale = 0.8 if q == "low" else 1.0
	RenderingServer.directional_shadow_atlas_set_size(4096 if hi else 2048, hi)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH if ultra else (RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if hi else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if q == "medium" else RenderingServer.SHADOW_QUALITY_HARD)))
	# half-resolution screen-space effects keep High / Ultra affordable
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if ultra else (RenderingServer.ENV_SSAO_QUALITY_LOW if hi else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW), true, 0.5, 2, 50, 300)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 2, 50, 300)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_30_FRAMES)
	if sun:
		sun.shadow_enabled = q != "low"
		sun.shadow_blur = 1.0 if hi else 1.6
	# dim side lights on low to save fragment cost
	for l in point_lights:
		if is_instance_valid(l):
			(l as Light3D).visible = q != "low" or (l as Light3D).light_energy > 15 * Lighting.POINT_SCALE
	if e:
		e.glow_enabled = q != "low"
		e.ssao_enabled = hi  # tried on Medium: it cost the dev laptop its 60 fps on Crossroads
		e.ssao_radius = 1.2
		e.ssao_intensity = 1.6
		# screen-space reflections: off for now (they streak on the glossy plastic toys)
		e.ssr_enabled = false
		e.ssr_max_steps = 48 if ultra else 32
		e.ssr_fade_in = 0.15
		e.ssr_fade_out = 2.0
		e.ssr_depth_tolerance = 0.3
		# light bouncing off coloured surfaces, and global illumination that settles light into corners
		e.ssil_enabled = ultra
		e.ssil_radius = 4.0
		e.ssil_intensity = 0.8
		e.sdfgi_enabled = ultra
		e.sdfgi_use_occlusion = true
		e.sdfgi_cascades = 3
		e.sdfgi_min_cell_size = 1.0
		e.sdfgi_energy = 0.8
		e.volumetric_fog_enabled = false  # too costly for the gain (5 fps on the dev laptop with it)
		e.volumetric_fog_density = 0.0025
		e.volumetric_fog_albedo = Color(1, 0.97, 0.92)
		e.volumetric_fog_ambient_inject = 0.4
	_apply_blur()


func set_menu_blur(on: bool) -> void:
	menu_blur = on
	_apply_blur()


func _apply_blur() -> void:
	var on := menu_blur and quality != "low"
	cam_attr.dof_blur_far_enabled = on
	cam_attr.dof_blur_far_distance = 26
	cam_attr.dof_blur_far_transition = 18
	cam_attr.dof_blur_near_enabled = on
	cam_attr.dof_blur_near_distance = 8
	cam_attr.dof_blur_near_transition = 5
	cam_attr.dof_blur_amount = 0.06


func set_motion_blur(on: bool) -> void:
	motion_blur = on


func set_viewmodel_visible(v: bool) -> void:
	vm_layer.visible = v


func _process(_dt: float) -> void:
	# the viewmodel camera has the same aspect as the world camera (SubViewportContainer stretches)
	pass
