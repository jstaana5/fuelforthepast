extends "res://past_scene.gd"
## Letter memory: "Ink and old paper. She's at her desk, writing, her
## handwriting loopy and slanted." A still, hushed desk nook in the evening.
## She sits with her back to the door, which is why the first thing she says
## is "Oh! Don't read over my shoulder." The dialogue flow, countdown, HUD and
## the Sister model all come from past_scene.gd; this script only replaces the
## procedural desk room with one built for this memory, and seats her at it.
##
## Step 1 — room geometry, props and her seated pose. Lighting and environment
## are still the inherited ones; step 2 replaces them.

# --- Measured from the .glb files, so furniture stands ON the floor ----------
# desk.glb      bbox y 0.000 .. 0.384, centre 0.192
# chairDesk.glb bbox y 0.000 .. 0.418, centre 0.209
# bedSingle.glb bbox y -0.130 .. 0.375, centre 0.122
const DESK_TOP := 0.75
## The one number worth nudging by eye: the chair's seat height.
const CHAIR_SEAT_Y := 0.44

const DESK_SPOT := Vector3(-1.3, 0.0, -5.1)
const CHAIR_SPOT := Vector3(-1.3, 0.0, -4.35)
const WINDOW_CENTER := Vector3(-1.3, 2.1, -5.82)
const WINDOW_SIZE := Vector2(2.3, 1.3)
## The memory object: the letter she is part way through.
const LETTER_SPOT := Vector3(-1.15, DESK_TOP, -4.95)

## Where the wall clock hangs, and where the ticking comes from.
const CLOCK_SPOT := Vector3(2.6, 2.6, -5.78)

var _sister_skeleton: Skeleton3D
var _desk_lamp: OmniLight3D
var _lamp_shade_material: StandardMaterial3D
var _writing_pen: Node3D
var _pen_sound: AudioStreamPlayer3D


func _build_room() -> void:
	# Debug only: lets you press F6 on this scene to test it on its own.
	if OS.is_debug_build() and GameState.chosen_object.is_empty():
		GameState.start_past(scene_id)
	_add_light()
	_add_floor_and_walls()
	_build_desk_nook()
	_add_window_light_shaft()
	_add_sister()
	_seat_sister_at_desk()
	_add_player()
	_soften_key_light_shadows()
	_add_room_ambience()
	_add_small_animations()


## She never walks in this scene, so the inherited patrol is switched off.
func _physics_process(_delta: float) -> void:
	pass


# --- Step 2: lighting and environment ----------------------------------------

## Three dynamic lights, all of them warm: the low evening sun raking in
## through the window (directional), the window itself (omni, added by
## _add_sun_in_window in step 1), and the desk lamp (omni, _dress_the_desk).
## Everything else is environment. The room is meant to be the quietest of the
## memories: warm, low contrast, and fading off into the dark at the edges.
func _add_light() -> void:
	var world := WorldEnvironment.new()
	world.name = "LetterEnvironment"
	var env := Environment.new()

	# No sky: the walls close the room in. The background only shows where the
	# fog swallows the far corners, so it is the same warm dark as the fog.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.10, 0.07)

	# Bounce light off warm wood and paper, a touch dimmer than the kitchen
	# and the car: this scene is hushed.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.78, 0.58)
	env.ambient_light_energy = 0.56

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.0

	# Glow, tuned like the car: the window pane, the lamp shade and the soft
	# highlight on the letter bleed gently into the air without blowing out.
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.88

	# Fog: thin, and the colour of the light rather than grey, so the far
	# corners of the room sink into warm darkness instead of going foggy-white.
	# This is the "memory fading at the edges" look.
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.18, 0.12)
	env.fog_light_energy = 1.0
	env.fog_density = 0.027
	env.fog_sky_affect = 0.0

	# A shade less contrast and colour than reality, like a remembered room.
	env.adjustment_enabled = true
	env.adjustment_contrast = 0.97
	env.adjustment_saturation = 0.9

	# Depth of field: she and the desk stay sharp from where you come in
	# (about 8.5 m away), and the corners behind them soften.
	var camera := CameraAttributesPractical.new()
	camera.dof_blur_far_enabled = true
	camera.dof_blur_far_distance = 9.0
	camera.dof_blur_far_transition = 6.0
	camera.dof_blur_amount = 0.05

	world.environment = env
	world.camera_attributes = camera
	add_child(world)

	# The low evening sun, coming in through the window behind the desk and
	# raking across the room toward the door. #FFB070, near enough.
	var evening := DirectionalLight3D.new()
	evening.name = "EveningSun"
	evening.rotation_degrees = Vector3(-24.0, 180.0, 0.0)
	evening.light_color = Color(1.0, 0.7, 0.44)
	evening.light_energy = 0.55
	# No shadows: a closed room would block this light entirely.
	evening.shadow_enabled = false
	add_child(evening)


## The visible beam of evening light falling from the window across the desk
## and onto the floorboards. Three soft quads crossed around the beam axis, so
## it reads as a volume from any angle, plus the warm pool where it lands.
## Geometry only, no extra lights. The dust motes live inside it in step 3.
func _add_window_light_shaft() -> void:
	var beam_length := 6.0
	var beam := Node3D.new()
	beam.name = "WindowLightShaft"
	beam.position = WINDOW_CENTER + Vector3(0.0, -0.05, 0.28)
	# Matches the EveningSun pitch, so the beam and the lighting agree.
	beam.rotation.x = deg_to_rad(24.0)
	add_child(beam)

	for index in range(3):
		var pivot := Node3D.new()
		pivot.name = "ShaftPlane%d" % index
		pivot.rotation.z = float(index) * PI / 3.0
		beam.add_child(pivot)
		var pane := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(WINDOW_SIZE.x * 0.92, beam_length)
		pane.mesh = mesh
		# Turn the quad so its long axis runs down the beam.
		pane.rotation.x = PI / 2.0
		pane.position = Vector3(0.0, 0.0, beam_length * 0.45)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.material_override = _shaft_material(0.055)
		pivot.add_child(pane)

	# Where the beam lands on the floorboards, just short of the rug.
	var pool := MeshInstance3D.new()
	pool.name = "LightPool"
	var pool_mesh := QuadMesh.new()
	pool_mesh.size = Vector2(2.4, 3.0)
	pool.mesh = pool_mesh
	pool.position = Vector3(WINDOW_CENTER.x, 0.025, -0.4)
	pool.rotation.x = -PI / 2.0
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.material_override = _shaft_material(0.09)
	add_child(pool)


## Soft-edged additive warm light, reusing the shared radial dot texture.
func _shaft_material(alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = _soft_dot_texture()
	material.albedo_color = Color(1.0, 0.72, 0.45, alpha)
	return material


# --- The room ----------------------------------------------------------------

func _build_desk_nook() -> void:
	# --- Background: window, desk, shelves, the wall above the desk ---------
	_build_evening_window()
	_add_model("desk", DESK_SPOT, Vector3(1.5, DESK_TOP, 0.78))
	_add_model("chairDesk", CHAIR_SPOT, Vector3(0.5, 0.92, 0.5), PI)
	_build_shelves(Vector3(-4.9, 0.0, -5.4))
	_build_wall_shelf(Vector3(-3.9, 1.95, -5.78))
	_build_corkboard(Vector3(0.9, 2.15, -5.78))
	# The clock the ticking comes from in step 3.
	_add_wall_clock(CLOCK_SPOT)

	# --- Middle ground: the bed you can wait on, rug, side table -----------
	_build_bed(Vector3(3.6, 0.0, -4.85))
	_add_model("rugRectangle", Vector3(0.4, 0.0, -2.5), Vector3(3.0, 0.0, 2.0))
	var side_top := _add_small_table(Vector3(5.1, 0.0, -1.6), Vector2(0.5, 0.42), 0.56, Color(0.5, 0.34, 0.24))
	_add_mug(Vector3(5.1, side_top, -1.6), Color(0.84, 0.74, 0.6), 0.5)
	_add_plant(Vector3(-5.1, 0.0, -2.2), 1.3)

	# --- Foreground: door, bin, the everyday mess near the desk ------------
	_add_door_on_front_wall(3.5, Color(0.55, 0.36, 0.22))
	_build_waste_basket(Vector3(-2.75, 0.0, -4.3))
	_build_envelope_crate(Vector3(-2.9, 0.0, -5.2))
	_add_book_stack(Vector3(-3.4, 0.0, -2.9))
	_add_shoe_pair(Vector3(1.9, 0.0, 1.4), Color(0.5, 0.34, 0.24), -0.4)
	_add_floor_cushion(Vector3(-3.6, 0.0, 1.9), Color(0.78, 0.56, 0.38))

	# --- Everything she is in the middle of doing --------------------------
	_dress_the_desk()
	_add_cardigan_on_chair()
	_scatter_stamps()
	_add_letter_prop()


## Evening light, low and warm, coming in over the desk.
func _build_evening_window() -> void:
	_add_window(WINDOW_CENTER, WINDOW_SIZE, Color(1.0, 0.69, 0.44))
	_add_sun_in_window(WINDOW_CENTER)
	_add_curtains(WINDOW_CENTER, WINDOW_SIZE, Color(0.68, 0.42, 0.28), true)


## Two narrow open shelves side by side behind the desk.
func _build_shelves(position: Vector3) -> void:
	for index in range(2):
		var spot := position + Vector3(index * 0.82, 0.0, 0.0)
		_add_model("bookcaseOpen", spot, Vector3(0.8, 1.8, 0.36))
	_add_model("books", position + Vector3(0.0, 1.8, 0.0), Vector3(0.3, 0.2, 0.2))
	_add_globe(position + Vector3(0.82, 1.8, 0.0))


## A plank shelf on the wall beside the window: jars, a tin, more paper.
func _build_wall_shelf(position: Vector3) -> void:
	_add_detail_box(position, Vector3(1.5, 0.06, 0.3), Color(0.5, 0.34, 0.22))
	for bracket_x: float in [-0.56, 0.56]:
		_add_detail_box(position + Vector3(bracket_x, -0.09, 0.0), Vector3(0.05, 0.13, 0.22), Color(0.4, 0.27, 0.18))
	_add_pencil_cup(position + Vector3(-0.5, 0.03, 0.0), Color(0.56, 0.4, 0.28))
	_add_bottle(position + Vector3(-0.1, 0.03, 0.02), Color(0.72, 0.62, 0.46), Color(0.4, 0.3, 0.2), 0.16, 0.05)
	_add_book_stack(position + Vector3(0.42, 0.03, 0.0))


## "Only for things I might forget." Her lists, pinned up and overlapping.
func _build_corkboard(position: Vector3) -> void:
	_add_detail_box(position, Vector3(1.15, 0.85, 0.05), Color(0.62, 0.45, 0.28))
	_add_detail_box(position + Vector3(0.0, 0.0, 0.03), Vector3(1.05, 0.75, 0.02), Color(0.72, 0.56, 0.36))
	var notes: Array = [
		[Vector3(-0.3, 0.16, 0.05), Vector2(0.3, 0.36), 0.06, Color(0.95, 0.92, 0.84)],
		[Vector3(0.08, 0.2, 0.06), Vector2(0.26, 0.3), -0.09, Color(0.93, 0.88, 0.72)],
		[Vector3(0.34, -0.1, 0.05), Vector2(0.28, 0.34), 0.04, Color(0.9, 0.9, 0.86)],
		[Vector3(-0.22, -0.2, 0.06), Vector2(0.32, 0.26), -0.05, Color(0.94, 0.9, 0.8)],
	]
	for note: Array in notes:
		var offset: Vector3 = note[0]
		var size: Vector2 = note[1]
		var tilt: float = note[2]
		var paper: Color = note[3]
		var sheet := _add_detail_box(position + offset, Vector3(size.x, size.y, 0.015), paper)
		sheet.rotation.z = tilt
		# Ruled lines, so they read as lists rather than blank paper.
		for line in range(3):
			var ruled := _add_detail_box(
				position + offset + Vector3(0.0, size.y * 0.22 - line * size.y * 0.2, 0.012),
				Vector3(size.x * 0.62, 0.012, 0.012),
				Color(0.55, 0.5, 0.45)
			)
			ruled.rotation.z = tilt
		_add_sphere(position + offset + Vector3(0.0, size.y * 0.42, 0.03), Vector3.ONE * 0.035, Color(0.82, 0.3, 0.26), self, "Pin")


## The bed from the third opening choice: "Sit on the bed and wait quietly."
func _build_bed(position: Vector3) -> void:
	var top := _add_bed(position, Color(0.6, 0.42, 0.36))
	# The book she left open on the cover.
	_add_open_book(Vector3(position.x + 0.4, top + 0.004, position.z + 0.1), -0.35, Color(0.4, 0.3, 0.22))


## Ink, pens, loose paper, the lamp. Nothing on this desk is square to anything.
func _dress_the_desk() -> void:
	# The lamp: this room's warm key light. It fades out on the end line.
	# Slightly the brightest omni in the room, so _soften_key_light_shadows
	# picks it and the clutter on the desk casts soft shadows.
	_add_model("lampSquareTable", Vector3(-0.42, DESK_TOP, -5.3), Vector3(0.22, 0.42, 0.22), -0.5)
	_desk_lamp = _add_lamp_light(Vector3(-0.42, DESK_TOP + 0.5, -5.25), Color(1.0, 0.7, 0.4), 0.85, 3.8)
	# The shade itself glows, so it blooms in the environment's glow pass. It
	# gets its own material rather than a cached one, because the flicker in
	# _flicker_desk_lamp animates it.
	var shade := _add_sphere(Vector3(-0.42, DESK_TOP + 0.46, -5.3), Vector3(0.3, 0.22, 0.3), Color(1.0, 0.82, 0.58), self, "LampShadeGlow")
	_lamp_shade_material = StandardMaterial3D.new()
	_lamp_shade_material.albedo_color = Color(1.0, 0.8, 0.56)
	_lamp_shade_material.emission_enabled = true
	_lamp_shade_material.emission = Color(1.0, 0.8, 0.56)
	_lamp_shade_material.emission_energy_multiplier = 1.4
	shade.material_override = _lamp_shade_material
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# "Ink and old paper."
	_add_bottle(Vector3(-0.78, DESK_TOP, -5.18), Color(0.14, 0.17, 0.33), Color(0.16, 0.13, 0.11), 0.09, 0.035)
	_add_pencil_cup(Vector3(-2.0, DESK_TOP, -5.3), Color(0.5, 0.36, 0.26))
	_add_papers(Vector3(-1.85, DESK_TOP, -4.88), Color(0.93, 0.89, 0.78), [
		Vector3(0.0, 0.0, 0.12),
		Vector3(0.05, 0.03, -0.22),
		Vector3(-0.04, -0.02, 0.38),
	])
	# Her favourite pen, resting where she set it down.
	var pen := _prop_root(Vector3(-0.95, DESK_TOP + 0.01, -4.78), 0.55, "FavouritePen")
	var pen_body := _part_cylinder(pen, Vector3.ZERO, 0.009, 0.15, Color(0.22, 0.3, 0.48))
	pen_body.rotation.x = PI / 2.0
	var pen_cap := _part_cylinder(pen, Vector3(0.0, 0.0, 0.085), 0.007, 0.03, Color(0.86, 0.72, 0.4))
	pen_cap.rotation.x = PI / 2.0
	# A photo of the two of us propped at the back of the desk.
	_add_photo_frame(Vector3(-2.15, DESK_TOP, -5.5), 0.35, Color(0.42, 0.28, 0.18), Color(0.86, 0.66, 0.5))


## "You have a little stack of envelopes beside the desk."
func _build_envelope_crate(position: Vector3) -> void:
	var root := _prop_root(position, 0.18, "EnvelopeCrate")
	var wood := Color(0.56, 0.4, 0.28)
	_part_box(root, Vector3(0.0, 0.2, 0.0), Vector3(0.44, 0.4, 0.36), wood)
	_part_box(root, Vector3(0.0, 0.41, 0.0), Vector3(0.5, 0.03, 0.42), wood.lightened(0.1))
	# The stack itself, leaning the way a stack leans.
	for index in range(7):
		var lean := 0.03 * float(index % 3) - 0.03
		var envelope := _part_box(
			root,
			Vector3(lean * 0.6, 0.44 + index * 0.016, lean),
			Vector3(0.34, 0.014, 0.23),
			Color(0.92, 0.88, 0.78) if index % 2 == 0 else Color(0.84, 0.86, 0.9)
		)
		envelope.rotation.y = lean * 1.6
	# One blue envelope, "hiding under the paper".
	_part_box(root, Vector3(0.06, 0.45, 0.26), Vector3(0.33, 0.014, 0.22), Color(0.62, 0.72, 0.86))


## "The stamps keep escaping." A few on the desk, a few that got away.
func _scatter_stamps() -> void:
	var stamps: Array = [
		Vector3(-0.72, DESK_TOP + 0.006, -4.74),
		Vector3(-0.6, DESK_TOP + 0.006, -4.88),
		Vector3(-1.62, DESK_TOP + 0.006, -5.12),
		Vector3(-2.4, 0.016, -4.62),
		Vector3(-2.05, 0.016, -4.05),
	]
	for index in range(stamps.size()):
		var spot: Vector3 = stamps[index]
		var stamp := _add_detail_box(spot, Vector3(0.05, 0.004, 0.06), Color(0.9, 0.86, 0.76))
		stamp.rotation.y = 0.4 * float(index) - 0.6
		var motif := _add_detail_box(spot + Vector3(0.0, 0.003, 0.0), Vector3(0.03, 0.003, 0.038), Color(0.46, 0.56, 0.44))
		motif.rotation.y = stamp.rotation.y


## A cardigan left over the back of the chair.
func _add_cardigan_on_chair() -> void:
	var back_y := CHAIR_SEAT_Y + 0.3
	var root := _prop_root(Vector3(CHAIR_SPOT.x, back_y, CHAIR_SPOT.z + 0.16), 0.08, "Cardigan")
	var wool := Color(0.72, 0.5, 0.42)
	_part_box(root, Vector3(0.0, 0.0, 0.0), Vector3(0.46, 0.3, 0.07), wool)
	_part_box(root, Vector3(-0.2, -0.22, 0.01), Vector3(0.11, 0.3, 0.06), wool.darkened(0.08))
	_part_box(root, Vector3(0.21, -0.18, 0.0), Vector3(0.11, 0.26, 0.06), wool.darkened(0.12))


## Paper that did not make it, in and around the bin.
func _build_waste_basket(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "WasteBasket")
	_part_cylinder(root, Vector3(0.0, 0.16, 0.0), 0.16, 0.32, Color(0.42, 0.32, 0.24))
	_part_cylinder(root, Vector3(0.0, 0.325, 0.0), 0.17, 0.02, Color(0.5, 0.38, 0.28))
	for ball: Vector3 in [Vector3(-0.04, 0.3, 0.03), Vector3(0.05, 0.33, -0.02)]:
		_part_sphere(root, ball, Vector3(0.09, 0.08, 0.09), Color(0.92, 0.89, 0.8))
	for miss: Vector3 in [Vector3(0.3, 0.07, 0.22), Vector3(-0.34, 0.065, -0.1)]:
		_add_sphere(position + miss, Vector3(0.085, 0.075, 0.08), Color(0.92, 0.89, 0.8), self, "CrumpledPaper")


# --- The memory object -------------------------------------------------------

## The letter, half written, with her loopy slanted hand across it. The words
## themselves are never shown: only the shape of the writing.
func _add_letter_prop() -> void:
	var root := _prop_root(LETTER_SPOT, -0.12, "MemoryLetter")
	_part_box(root, Vector3(0.0, 0.004, 0.0), Vector3(0.24, 0.004, 0.33), Color(0.95, 0.92, 0.83))
	# Lines of handwriting: shorter and more ragged toward the bottom, where
	# she stopped. Slanted, never straight.
	var ink := Color(0.19, 0.22, 0.38)
	for line in range(9):
		var length := 0.19 - 0.012 * float(line % 4)
		if line == 8:
			length = 0.07
		var stroke := _part_box(
			root,
			Vector3(-0.012 + 0.004 * float(line % 3), 0.007, -0.13 + line * 0.031),
			Vector3(length, 0.002, 0.007),
			ink
		)
		stroke.rotation.y = -0.045
	_add_focus_glow(LETTER_SPOT + Vector3(0.0, 0.08, 0.0), 0.3)


# --- Seating her at the desk -------------------------------------------------
# The two-bone reach and bone-aiming below follow past_cassette.gd, where the
# same approach seats her in the driver's seat.

## She sits facing the desk and the window, back to the door, pen in her right
## hand, left hand holding the page still.
func _seat_sister_at_desk() -> void:
	if not is_instance_valid(_sister):
		return
	_sister_skeleton = _sister.find_child("Skeleton3D", true, false) as Skeleton3D
	if _sister_skeleton == null:
		push_error("The Sister has no Skeleton3D, so she cannot be seated at the desk.")
		return
	# She never walks here, so take her out of physics entirely.
	_sister.collision_layer = 0
	_sister.collision_mask = 0
	_sister.set_physics_process(false)
	# The model faces +Z; the desk is at -Z.
	_sister.position = CHAIR_SPOT
	_sister.rotation = Vector3(0.0, PI, 0.0)

	# Drop her so her pelvis sits on the chair.
	var pelvis_world := _bone_world_position("pelvis")
	_sister.global_position += Vector3(CHAIR_SPOT.x, CHAIR_SEAT_Y, CHAIR_SPOT.z) - pelvis_world

	var forward := Vector3(0.0, 0.0, -1.0)
	var down := Vector3(0.0, -1.0, 0.0)
	var left := Vector3(-1.0, 0.0, 0.0)
	for side in ["l", "r"]:
		var outward := left if side == "l" else -left
		_aim_bone("thigh_" + side, "calf_" + side, forward + down * 0.1 + outward * 0.1)
		_aim_bone("calf_" + side, "foot_" + side, down + forward * 0.2)
		_aim_bone("foot_" + side, "ball_" + side, forward + down * 0.25)

	# Left hand holds the page; right hand writes.
	_reach_arm("l", Vector3(LETTER_SPOT.x - 0.26, DESK_TOP + 0.05, LETTER_SPOT.z + 0.08), down + left * 0.8)
	_reach_arm("r", Vector3(LETTER_SPOT.x + 0.12, DESK_TOP + 0.06, LETTER_SPOT.z + 0.04), down + (-left) * 0.6)
	_add_writing_pen()


## The pen in her writing hand, nib down on the page. "This pen. It skips
## sometimes, but it has a nice sound."
func _add_writing_pen() -> void:
	var nib := Vector3(LETTER_SPOT.x + 0.1, DESK_TOP + 0.012, LETTER_SPOT.z - 0.02)
	var root := _prop_root(nib, 0.0, "WritingPen")
	# Leaning back toward her hand, and tipped slightly across the page.
	root.rotation = Vector3(deg_to_rad(38.0), 0.0, deg_to_rad(-12.0))
	_part_cylinder(root, Vector3(0.0, 0.08, 0.0), 0.008, 0.155, Color(0.22, 0.3, 0.48))
	_part_cylinder(root, Vector3(0.0, 0.006, 0.0), 0.004, 0.014, Color(0.86, 0.72, 0.4))
	_part_cylinder(root, Vector3(0.0, 0.135, 0.0), 0.009, 0.03, Color(0.86, 0.72, 0.4))
	_writing_pen = root


## Two-bone reach: bends the elbow toward pole_direction so the wrist lands on
## target (or as close as the arm allows).
func _reach_arm(side: String, target: Vector3, pole_direction: Vector3) -> void:
	var upper := "upperarm_" + side
	var lower := "lowerarm_" + side
	var hand := "hand_" + side
	var shoulder := _bone_world_position(upper)
	var upper_length := shoulder.distance_to(_bone_world_position(lower))
	var lower_length := _bone_world_position(lower).distance_to(_bone_world_position(hand))
	var to_target := target - shoulder
	var direction := to_target.normalized()
	var distance := clampf(to_target.length(), 0.01, (upper_length + lower_length) * 0.999)
	var pole := pole_direction - direction * pole_direction.dot(direction)
	if pole.length_squared() < 0.0001:
		pole = Vector3.DOWN
	pole = pole.normalized()
	var along := (upper_length * upper_length - lower_length * lower_length + distance * distance) / (2.0 * distance)
	var bend := sqrt(maxf(upper_length * upper_length - along * along, 0.0))
	var elbow := shoulder + direction * along + pole * bend
	_aim_bone(upper, lower, elbow - shoulder)
	_aim_bone(lower, hand, target - _bone_world_position(lower))


## Rotates bone_name so the segment toward child_name points along world_direction.
func _aim_bone(bone_name: String, child_name: String, world_direction: Vector3) -> void:
	var skeleton := _sister_skeleton
	var bone := skeleton.find_bone(bone_name)
	var child := skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		push_error("Sister skeleton is missing bone '%s' or '%s'." % [bone_name, child_name])
		return
	skeleton.force_update_all_bone_transforms()
	var desired := (skeleton.global_basis.inverse() * world_direction).normalized()
	var bone_pose := skeleton.get_bone_global_pose(bone)
	var current := (skeleton.get_bone_global_pose(child).origin - bone_pose.origin).normalized()
	if current.is_equal_approx(desired):
		return
	var arc := Quaternion(current, desired)
	var parent := skeleton.get_bone_parent(bone)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var local_basis := parent_basis.orthonormalized().inverse() * (Basis(arc) * bone_pose.basis.orthonormalized())
	skeleton.set_bone_pose_rotation(bone, local_basis.get_rotation_quaternion())
	skeleton.force_update_all_bone_transforms()


func _bone_world_position(bone_name: String) -> Vector3:
	var bone := _sister_skeleton.find_bone(bone_name)
	if bone < 0:
		push_error("Sister skeleton is missing bone '%s'." % bone_name)
		return _sister.global_position
	return _sister_skeleton.global_transform * _sister_skeleton.get_bone_global_pose(bone).origin


# --- Step 3: ambience and small looping animations ---------------------------

## The sound of the room: low room tone, the clock on the wall, and her pen
## every so often. Each of the three looks for a real file under
## res://audio/ambience/ first, so dropping one in later needs no code change.
func _add_room_ambience() -> void:
	# Room tone, from the inherited loader: res://audio/ambience/letter.ogg if
	# you add one, otherwise a soft generated hush. Quieter than the other
	# rooms, because this memory is the still one.
	_add_ambient_sound(Vector3(-1.3, 1.2, -4.6), 0.02, 2.0)

	# The clock on the back wall, ticking once a second.
	var clock := AudioStreamPlayer3D.new()
	clock.name = "ClockTick"
	clock.position = CLOCK_SPOT + Vector3(0.0, 0.0, 0.2)
	clock.stream = _optional_audio("letter_clock")
	if clock.stream == null:
		clock.stream = _make_tick_loop()
	clock.volume_db = -19.0
	clock.unit_size = 3.5
	clock.max_distance = 18.0
	clock.autoplay = true
	add_child(clock)

	# Her pen. Played on a timer rather than looped, so it comes and goes.
	_pen_sound = AudioStreamPlayer3D.new()
	_pen_sound.name = "PenScratch"
	_pen_sound.position = LETTER_SPOT + Vector3(0.0, 0.1, 0.0)
	var pen_stream := _optional_audio("letter_pen")
	_pen_sound.stream = pen_stream if pen_stream != null else _make_scratch_sound()
	_pen_sound.volume_db = -14.0
	_pen_sound.unit_size = 2.4
	_pen_sound.max_distance = 12.0
	add_child(_pen_sound)

	var pen_timer := Timer.new()
	pen_timer.name = "PenScratchTimer"
	pen_timer.one_shot = false
	pen_timer.wait_time = randf_range(2.2, 4.0)
	pen_timer.timeout.connect(_on_pen_scratch_due.bind(pen_timer))
	add_child(pen_timer)
	pen_timer.start()


## One stroke of the pen: the sound, and the nib moving a few millimetres
## across the page. Stops once the memory is over.
func _on_pen_scratch_due(timer: Timer) -> void:
	timer.wait_time = randf_range(2.4, 6.0)
	if not GameState.past_active or not is_instance_valid(_pen_sound):
		return
	_pen_sound.pitch_scale = randf_range(0.92, 1.1)
	_pen_sound.play()
	if not is_instance_valid(_writing_pen):
		return
	var rest := _writing_pen.position
	var stroke := create_tween()
	stroke.tween_property(_writing_pen, "position", rest + Vector3(0.022, 0.0, 0.006), 0.18) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	stroke.tween_property(_writing_pen, "position", rest, 0.24) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Everything in the room that moves: the lamp, the curtain, the dust in the
## beam, the glow on the letter (already pulsing from step 1) and the player's
## own breathing. All of it is slow and small on purpose.
func _add_small_animations() -> void:
	_flicker_desk_lamp()
	_add_swaying_sheer(WINDOW_CENTER, WINDOW_SIZE)
	# Dust drifting down the shaft of evening light, between the window and
	# the floor where the beam lands.
	_add_dust_motes(Vector3(-1.3, 1.35, -3.1), Vector3(1.0, 1.15, 2.1), 34, Color(1.0, 0.86, 0.62))
	# A thinner scatter over the desk itself, caught in the lamplight.
	_add_dust_motes(Vector3(-1.1, DESK_TOP + 0.45, -5.0), Vector3(0.9, 0.4, 0.5), 14, Color(1.0, 0.84, 0.6), 0.012)
	_add_camera_breath()


## An old bulb: mostly steady, with the occasional dip. Uneven step lengths
## keep it from reading as a pulse.
func _flicker_desk_lamp() -> void:
	if not is_instance_valid(_desk_lamp) or _lamp_shade_material == null:
		return
	var steps: Array = [
		[0.85, 1.7],
		[0.79, 0.45],
		[0.87, 2.3],
		[0.81, 0.3],
		[0.84, 1.2],
		[0.75, 0.22],
		[0.86, 2.8],
	]
	var tween := create_tween().set_loops()
	for step: Array in steps:
		var energy: float = step[0]
		var seconds: float = step[1]
		tween.tween_property(_desk_lamp, "light_energy", energy, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(_lamp_shade_material, "emission_energy_multiplier", energy * 1.65, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A slow rise and fall on the camera, so standing still never looks frozen.
## Head height only: it does not touch mouse look.
func _add_camera_breath() -> void:
	if not is_instance_valid(_player):
		return
	var head := _player.get_node_or_null("Head") as Node3D
	if head == null:
		return
	var rest_y := head.position.y
	var tween := create_tween().set_loops()
	tween.tween_property(head, "position:y", rest_y + 0.014, 2.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(head, "position:y", rest_y, 3.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# --- Generated sounds --------------------------------------------------------

## Returns res://audio/ambience/<name>.ogg|wav|mp3 if you have added one.
func _optional_audio(file_name: String) -> AudioStream:
	for extension in ["ogg", "wav", "mp3"]:
		var path: String = AMBIENCE_FOLDER + file_name + "." + extension
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				if "loop" in stream:
					stream.set("loop", true)
				return stream
	return null


## Two seconds: a tick, then a slightly duller tock.
func _make_tick_loop() -> AudioStreamWAV:
	var mix_rate := 22050
	var length := mix_rate * 2
	var samples := PackedFloat32Array()
	samples.resize(length)
	samples.fill(0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(scene_id + "_clock")
	samples = _write_click(samples, mix_rate, 0.0, 1850.0, 0.5, rng)
	samples = _write_click(samples, mix_rate, 1.0, 1320.0, 0.4, rng)
	return _samples_to_wav(samples, mix_rate, true)


## One short wooden click: a decaying tone with a little noise in the attack.
## Returns the samples rather than writing through the argument, so it does not
## depend on how packed arrays are passed.
func _write_click(samples: PackedFloat32Array, mix_rate: int, at_seconds: float, frequency: float, amplitude: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var start := int(at_seconds * float(mix_rate))
	var duration := int(float(mix_rate) * 0.035)
	for index in duration:
		var position := start + index
		if position >= samples.size():
			break
		var t := float(index) / float(mix_rate)
		var envelope := exp(-t * 120.0)
		var tone := sin(TAU * frequency * t)
		var noise := rng.randf_range(-1.0, 1.0) * 0.4
		samples[position] += (tone * 0.6 + noise) * envelope * amplitude
	return samples


## A short scrape of nib on paper: filtered noise under a couple of strokes.
func _make_scratch_sound() -> AudioStreamWAV:
	var mix_rate := 22050
	var length := int(float(mix_rate) * 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(scene_id + "_pen")
	var samples := PackedFloat32Array()
	samples.resize(length)
	var value := 0.0
	for index in length:
		var t := float(index) / float(length)
		# Two strokes inside one scratch, each fading in and out.
		var stroke := absf(sin(TAU * 1.5 * t))
		var envelope := sin(PI * t) * stroke
		value = lerpf(value, rng.randf_range(-1.0, 1.0), 0.55)
		samples[index] = value * envelope * 0.45
	return _samples_to_wav(samples, mix_rate, false)


func _samples_to_wav(samples: PackedFloat32Array, mix_rate: int, looping: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for index in samples.size():
		data.encode_s16(index * 2, int(clampf(samples[index], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream
