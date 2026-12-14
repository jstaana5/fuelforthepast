extends "res://past_scene.gd"
## Living-room memory: Sister and player sharing the couch on a cold movie night.
## Lighting environment, dialogue flow, and HUD all come from past_scene.gd.
## Steps 1–2 — room geometry, props, and bespoke lighting environment.

func _build_room() -> void:
	if OS.is_debug_build() and GameState.chosen_object.is_empty():
		GameState.start_past(scene_id)
	_add_light()
	_add_floor_and_walls()
	_build_living_room()
	_add_sister()
	_add_player()
	_add_tv_light()
	_soften_key_light_shadows()
	# Step 3 adds ambience and animations.


func _build_living_room() -> void:
	# Bookcase: right back corner
	_add_model("bookcaseOpen", Vector3(4.6, 0.0, -5.7), Vector3(0.8, 1.8, 0.36))

	# Area rug covering the seating zone
	_add_model("rugRectangle", Vector3(0.0, 0.0, -1.6), Vector3(3.2, 0.0, 2.2))

	# Couch: center of room, facing the TV on the back wall
	_build_couch(Vector3(0.0, 0.0, -2.65), Color(0.72, 0.42, 0.34))

	# Coffee table: between the door and the couch
	_build_coffee_table(Vector3(0.0, 0.0, -0.95))

	# TV unit: back wall, center
	_build_tv_unit(Vector3(0.0, 0.0, -5.65))

	# Floor lamp: left side of the couch, main warm light
	_build_floor_lamp(Vector3(-2.0, 0.0, -2.6))

	# Night window: left back wall
	var night_window := Vector3(-3.8, 2.1, -5.82)
	var window_size := Vector2(2.2, 1.3)
	_add_window(night_window, window_size, Color(0.12, 0.12, 0.27))
	_add_moon_and_stars(night_window)
	_add_curtains(night_window, window_size, Color(0.80, 0.50, 0.36))

	# String lights across the full width of the back wall
	_add_string_lights(-4.9, 4.9, 3.0, -5.62, Color(1.0, 0.68, 0.28))

	# Wall decor on either side of the TV
	_add_wall_poster(Vector3(2.0, 2.45, -5.78), Color(0.95, 0.78, 0.55), Color(0.78, 0.40, 0.30))
	_add_wall_record(Vector3(-2.0, 2.52, -5.78))

	# Corner plant: left side wall
	_add_plant(Vector3(-5.0, 0.0, -5.2), 1.7)

	# Foreground depth: door and everyday clutter near the entrance
	_add_door_on_front_wall(3.2, Color(0.55, 0.36, 0.26))
	_add_shoe_pair(Vector3(2.5, 0.0, 5.4), Color(0.25, 0.22, 0.28), -0.2)
	_add_floor_cushion(Vector3(-3.6, 0.0, 2.4), Color(0.85, 0.62, 0.42))

	# Open book on the floor, mid-room
	_add_open_book(Vector3(-1.4, 0.03, -0.8), 0.3, Color(0.42, 0.3, 0.5))

	# The memory object: her oversized sweater draped on the right arm of the couch.
	_add_sweater_prop(Vector3(1.1, 1.0, -2.65))
	_add_focus_glow(Vector3(1.1, 1.06, -2.65), 0.35)


func _build_couch(position: Vector3, fabric_color: Color) -> void:
	var dark := fabric_color.darkened(0.25)
	var trim := fabric_color.lightened(0.12)

	# Structural frame with collision so the Sister can be blocked during the chase
	_add_box(position + Vector3(0.0, 0.22, 0.0), Vector3(2.4, 0.44, 0.9), dark)
	_add_box(position + Vector3(-1.1, 0.58, 0.0), Vector3(0.2, 0.72, 0.9), dark)
	_add_box(position + Vector3(1.1, 0.58, 0.0), Vector3(0.2, 0.72, 0.9), dark)

	# Backrest — slight lean for comfort
	var backrest := _add_detail_box(
		position + Vector3(0.0, 0.76, -0.37),
		Vector3(2.4, 0.64, 0.18),
		fabric_color
	)
	backrest.rotation.x = 0.1

	# Three seat cushions
	for i in range(3):
		var cx := -0.72 + i * 0.72
		_add_detail_box(position + Vector3(cx, 0.47, -0.05), Vector3(0.68, 0.14, 0.76), trim)

	# Throw blanket draped over the back-left corner
	_add_folded_blanket(
		position + Vector3(-0.65, 0.98, -0.08),
		Vector3(0.56, 0.055, 0.42),
		Color(0.82, 0.68, 0.46),
		0.3
	)

	# Two throw pillows on the seat
	_add_sphere(
		position + Vector3(-0.5, 0.65, -0.07),
		Vector3(0.3, 0.24, 0.17),
		Color(0.9, 0.78, 0.55),
		self, "Pillow"
	)
	_add_sphere(
		position + Vector3(0.52, 0.65, -0.09),
		Vector3(0.26, 0.22, 0.15),
		Color(0.55, 0.42, 0.65),
		self, "Pillow"
	)


func _build_coffee_table(position: Vector3) -> void:
	_add_small_table(position, Vector2(1.1, 0.6), 0.42, Color(0.42, 0.26, 0.16))
	# Two mugs — one muted cream, one plum
	_add_mug(position + Vector3(-0.22, 0.42, 0.0), Color(0.93, 0.86, 0.74), 0.4)
	_add_mug(position + Vector3(0.14, 0.42, 0.1), Color(0.56, 0.38, 0.62), -0.6)
	# Popcorn bowl to the right of the mugs
	_build_popcorn_bowl(position + Vector3(0.3, 0.42, -0.08))


func _build_popcorn_bowl(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "PopcornBowl")
	_part_cylinder(root, Vector3(0.0, 0.055, 0.0), 0.14, 0.11, Color(0.9, 0.86, 0.72))
	for puff_pos in [
		Vector3(-0.06, 0.13, 0.04),
		Vector3(0.07, 0.13, -0.03),
		Vector3(0.0, 0.14, 0.08),
		Vector3(-0.09, 0.14, -0.04),
		Vector3(0.08, 0.15, 0.06),
	]:
		_part_sphere(root, puff_pos, Vector3(0.05, 0.04, 0.05), Color(0.98, 0.9, 0.72))


func _build_tv_unit(position: Vector3) -> void:
	# TV stand / cabinet
	_add_detail_box(
		position + Vector3(0.0, 0.25, 0.0),
		Vector3(1.8, 0.5, 0.4),
		Color(0.22, 0.14, 0.1)
	)
	# TV frame (bezel)
	_add_detail_box(
		position + Vector3(0.0, 0.93, 0.0),
		Vector3(1.3, 0.76, 0.06),
		Color(0.1, 0.08, 0.08)
	)
	# Screen face with static blue-ish glow. Flicker light added in step 3.
	var screen := _add_detail_box(
		position + Vector3(0.0, 0.93, 0.035),
		Vector3(1.22, 0.69, 0.012),
		Color(0.18, 0.28, 0.5)
	)
	screen.material_override = _glow_material(Color(0.22, 0.38, 0.75), 0.6)


func _build_floor_lamp(position: Vector3) -> void:
	# Pole and weighted base
	_add_rod_between(position, position + Vector3(0.0, 1.65, 0.0), 0.025, Color(0.3, 0.22, 0.16))
	_add_cylinder(position + Vector3(0.0, 0.025, 0.0), 0.12, 0.05, Color(0.3, 0.22, 0.16))

	# Tapered shade
	var shade := MeshInstance3D.new()
	shade.name = "LampShade"
	var shade_mesh := CylinderMesh.new()
	shade_mesh.top_radius = 0.12
	shade_mesh.bottom_radius = 0.22
	shade_mesh.height = 0.28
	shade.mesh = shade_mesh
	shade.position = position + Vector3(0.0, 1.78, 0.0)
	shade.material_override = _material(Color(0.9, 0.78, 0.55))
	add_child(shade)

	# Warm amber omni light (counted within the 3-4 light budget)
	var lamp_light := OmniLight3D.new()
	lamp_light.name = "LampLight"
	lamp_light.position = position + Vector3(0.0, 1.62, 0.0)
	lamp_light.light_color = Color(1.0, 0.72, 0.42)
	lamp_light.light_energy = 0.8
	lamp_light.omni_range = 4.5
	lamp_light.shadow_enabled = false
	add_child(lamp_light)


func _add_sweater_prop(position: Vector3) -> void:
	## An oversized knit sweater casually draped over the right arm of the couch.
	var root := _prop_root(position, 0.3, "MemorySweater")
	var warm := Color(0.72, 0.42, 0.28)
	# Main drape: wide fabric over the arm
	_part_box(root, Vector3(0.0, 0.0, 0.0), Vector3(0.38, 0.055, 0.52), warm)
	# Folded body beneath the drape
	_part_box(root, Vector3(0.04, -0.05, 0.1), Vector3(0.32, 0.075, 0.28), warm.darkened(0.08))
	# One sleeve hanging down off the side
	_part_box(root, Vector3(-0.08, -0.12, 0.08), Vector3(0.14, 0.18, 0.12), warm.darkened(0.12))
	# Knit-rib stripes across the drape
	for rib in range(4):
		var rz := -0.16 + rib * 0.1
		_part_box(root, Vector3(0.0, 0.016, rz), Vector3(0.38, 0.015, 0.012), Color(0.62, 0.34, 0.2))


# ---------------------------------------------------------------------------
# Step 2 — Lighting environment
# ---------------------------------------------------------------------------

func _add_light() -> void:
	## Two-source lighting: warm amber lamp (OmniLight in the lamp prop) + cool
	## blue TV fill (TVLight). The directional light is a barely-visible fill.
	var world := WorldEnvironment.new()
	var env := Environment.new()

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.11, 0.07)

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.76, 0.58)
	env.ambient_light_energy = 0.8

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	# Extra bloom so the TV screen, lamp shade, and string lights all bleed
	# softly into the air — the hallmark of the warm-room-at-night look.
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.1
	env.glow_hdr_threshold = 0.82

	# Fog: very low density in a warm-dark colour so only the far corners
	# fade into the night, while the lamp-lit couch area stays crisp.
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.17, 0.11)
	env.fog_density = 0.022
	env.fog_sky_affect = 0.0

	env.adjustment_enabled = true
	env.adjustment_contrast = 0.95
	env.adjustment_saturation = 0.88

	# DOF: edges of the room blur at ~8 m from the camera — same feel
	# as the other memory scenes but tuned for the living room depth.
	var cam := CameraAttributesPractical.new()
	cam.dof_blur_far_enabled = true
	cam.dof_blur_far_distance = 8.0
	cam.dof_blur_far_transition = 5.0
	cam.dof_blur_amount = 0.05

	world.environment = env
	world.camera_attributes = cam
	add_child(world)

	# Directional key: extremely soft — real illumination comes from
	# the two OmniLights, so this just lifts the darkest shadows a little.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30.0, 30.0, 0.0)
	key.light_color = Color(1.0, 0.64, 0.4)
	key.light_energy = 0.5
	add_child(key)


func _add_tv_light() -> void:
	## Static blue-ish fill from the TV screen. Animated flicker is added in step 3.
	## Counts as the fourth and final OmniLight in the scene budget.
	var tv_light := OmniLight3D.new()
	tv_light.name = "TVLight"
	tv_light.position = Vector3(0.0, 1.1, -4.4)
	tv_light.light_color = Color(1.0, 0.82, 0.6)
	tv_light.light_energy = 0.38
	tv_light.omni_range = 5.0
	tv_light.shadow_enabled = false
	add_child(tv_light)
