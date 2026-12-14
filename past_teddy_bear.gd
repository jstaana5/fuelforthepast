extends "res://past_scene.gd"
## Teddy bear memory: a small childhood bedroom at dusk, the night she said
## "Can't sleep? Move over." Twin beds under the window, a nightlight on the
## stand between them, a blanket fort in the corner, toys left where a kid
## dropped them. The dialogue flow, countdown, HUD and the Sister herself all
## come from past_scene.gd; this script only replaces the procedural nursery
## with a room built for this memory.
##
## Step 1 — room geometry and props. Lighting and environment are still the
## inherited ones; step 2 replaces them.

## Twin beds are built a little under adult scale so the room reads "small".
const BED_SCALE := 1.0
## Twin beds: cover top height (see _add_bed) and half extents.
const BED_TOP := 0.552
const BED_HALF_WIDTH := 0.6
const BED_HALF_LENGTH := 1.0

## Heads of both beds point at the back wall (-Z), as in _add_bed.
const MY_BED := Vector3(2.5, 0.0, -4.9)
const HER_BED := Vector3(-2.5, 0.0, -4.9)
const NIGHTSTAND := Vector3(0.0, 0.0, -5.62)
const WINDOW_CENTER := Vector3(0.0, 2.1, -5.82)
const WINDOW_SIZE := Vector2(1.8, 1.2)


func _build_room() -> void:
	# Debug only: lets you press F6 on this scene to test it on its own.
	if OS.is_debug_build() and GameState.chosen_object.is_empty():
		GameState.start_past(scene_id)
	_add_light()
	_add_floor_and_walls()
	_build_childhood_bedroom()
	_add_sister()
	_place_sister_by_the_bed()
	_add_player()
	_soften_key_light_shadows()
	# Step 2 adds the bespoke lighting environment.
	# Step 3 adds ambience and the small looping animations.


func _build_childhood_bedroom() -> void:
	# --- Background: back wall, window, the two beds ------------------------
	_build_dusk_window()
	_build_twin_bed(MY_BED, Color(0.46, 0.56, 0.78), Color(0.93, 0.89, 0.82))
	_build_twin_bed(HER_BED, Color(0.86, 0.55, 0.50), Color(0.92, 0.86, 0.80))
	_build_nightstand()
	_build_poster_wall()
	_add_wall_stars(Vector3(3.1, 2.65, -5.78), 4, Color(0.95, 0.82, 0.48))

	# Fairy lights strung along the back wall, over both beds.
	_add_string_lights(-4.6, 4.6, 3.0, -5.62, Color(1.0, 0.72, 0.38))

	# --- Middle ground: shelves, toy chest, dresser, rug --------------------
	_add_model("bookcaseOpen", Vector3(4.65, 0.0, -5.7), Vector3(0.8, 1.5, 0.36))
	_add_model("books", Vector3(4.85, 1.5, -5.7), Vector3(0.28, 0.2, 0.18))
	_add_toy_rocket(Vector3(4.4, 1.5, -5.7))
	_build_low_dresser(Vector3(-4.85, 0.0, -1.9))
	_build_toy_chest(Vector3(4.5, 0.0, -1.7))
	_add_model("rugRectangle", Vector3(0.0, 0.0, -1.3), Vector3(3.0, 0.0, 2.0))
	_add_plant(Vector3(-5.3, 0.0, -5.3), 1.3)

	# --- Foreground: the blanket fort and the door --------------------------
	_build_blanket_fort(Vector3(-3.5, 0.0, 1.5))
	_add_door_on_front_wall(3.4, Color(0.6, 0.4, 0.3))
	_add_laundry_basket(Vector3(4.6, 0.0, 2.6))

	# --- Clutter: nothing in this room is tidy ------------------------------
	_build_floor_clutter()

	# --- The memory object: the bear, left on my pillow ---------------------
	_add_teddy_bear_prop()


# --- Furniture ---------------------------------------------------------------

## One twin bed in its own blanket colour. Returns the height of the cover.
func _build_twin_bed(center: Vector3, blanket: Color, _linen: Color) -> float:
	return _add_bed(center, blanket, Vector2(BED_HALF_WIDTH * 2.0, BED_HALF_LENGTH * 2.0))


## The stand between the beds: nightlight, a cup of water, a bedtime book.
func _build_nightstand() -> void:
	var top := _add_small_table(NIGHTSTAND, Vector2(0.62, 0.46), 0.54, Color(0.56, 0.38, 0.26))
	_build_nightlight(Vector3(NIGHTSTAND.x - 0.16, top, NIGHTSTAND.z - 0.02))
	# "Want a sip of water? I put the cup right here."
	_build_water_cup(Vector3(NIGHTSTAND.x + 0.2, top, NIGHTSTAND.z + 0.06))
	_add_book_stack(Vector3(NIGHTSTAND.x + 0.04, top + 0.04, NIGHTSTAND.z - 0.12))


## A little mushroom-shaped nightlight. Its glow pulses in step 3.
func _build_nightlight(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "Nightlight")
	var glow_color := Color(1.0, 0.69, 0.44)
	_part_cylinder(root, Vector3(0.0, 0.025, 0.0), 0.075, 0.05, Color(0.84, 0.74, 0.62))
	_part_cylinder(root, Vector3(0.0, 0.09, 0.0), 0.028, 0.08, Color(0.9, 0.84, 0.74))
	var cap := _part_sphere(root, Vector3(0.0, 0.15, 0.0), Vector3(0.2, 0.14, 0.2), glow_color)
	cap.name = "NightlightCap"
	cap.material_override = _glow_material(glow_color, 1.8)

	var nightlight := OmniLight3D.new()
	nightlight.name = "NightlightGlow"
	nightlight.position = position + Vector3(0.0, 0.16, 0.0)
	nightlight.light_color = glow_color
	nightlight.light_energy = 0.75
	nightlight.omni_range = 4.6
	nightlight.shadow_enabled = false
	add_child(nightlight)


## Window above the nightstand, with the last of the dusk coming through.
func _build_dusk_window() -> void:
	_add_window(WINDOW_CENTER, WINDOW_SIZE, Color(0.96, 0.66, 0.42))
	_add_sun_in_window(WINDOW_CENTER)
	_add_curtains(WINDOW_CENTER, WINDOW_SIZE, Color(0.85, 0.58, 0.42))
	# Sill with a jar of odds and ends on it.
	_add_detail_box(WINDOW_CENTER + Vector3(0.0, -WINDOW_SIZE.y * 0.5 - 0.1, 0.12), Vector3(WINDOW_SIZE.x + 0.3, 0.07, 0.22), Color(0.88, 0.8, 0.66))
	_add_pencil_cup(WINDOW_CENTER + Vector3(0.62, -WINDOW_SIZE.y * 0.5 - 0.06, 0.12), Color(0.64, 0.5, 0.74))


## Kid art and posters, hung at kid height and not quite straight.
func _build_poster_wall() -> void:
	_add_wall_poster(Vector3(-2.5, 2.6, -5.78), Color(0.95, 0.86, 0.68), Color(0.82, 0.45, 0.35))
	_add_kid_wall_paper(Vector3(-4.3, 2.5, -5.78), Vector2(0.48, 0.4), Color(0.96, 0.92, 0.84), Color(0.86, 0.34, 0.3))
	_add_kid_wall_paper(Vector3(-3.6, 3.05, -5.78), Vector2(0.4, 0.46), Color(0.92, 0.94, 0.98), Color(0.3, 0.52, 0.82))
	_add_kid_wall_paper(Vector3(1.9, 2.55, -5.78), Vector2(0.44, 0.38), Color(0.96, 0.9, 0.78), Color(0.32, 0.7, 0.46))
	# A growth chart on the side wall, and a photo of the two of us.
	_add_detail_box(Vector3(5.88, 1.6, -3.4), Vector3(0.03, 1.8, 0.16), Color(0.93, 0.88, 0.76))
	for notch in range(6):
		_add_detail_box(Vector3(5.86, 0.95 + notch * 0.26, -3.4), Vector3(0.02, 0.018, 0.13), Color(0.72, 0.4, 0.3))
	_add_wall_frame(Vector3(-5.88, 2.2, -3.0), Color(0.45, 0.3, 0.2))


## Low dresser along the left wall, drawers not quite shut.
func _build_low_dresser(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "Dresser")
	var wood := Color(0.52, 0.36, 0.26)
	_part_box(root, Vector3(0.0, 0.46, 0.0), Vector3(0.56, 0.92, 1.5), wood)
	_part_box(root, Vector3(0.0, 0.94, 0.0), Vector3(0.62, 0.06, 1.58), wood.lightened(0.12))
	var drawer_offsets: Array[float] = [0.0, 0.06, 0.02]
	for index in range(drawer_offsets.size()):
		var drawer := _part_box(
			root,
			Vector3(0.29 + drawer_offsets[index], 0.22 + index * 0.27, 0.0),
			Vector3(0.04 + drawer_offsets[index] * 2.0, 0.22, 1.36),
			wood.lightened(0.08)
		)
		drawer.name = "Drawer%d" % index
		_part_sphere(root, Vector3(0.33 + drawer_offsets[index] * 2.0, 0.22 + index * 0.27, 0.0), Vector3(0.05, 0.05, 0.05), Color(0.86, 0.72, 0.44))
	# A sock half out of the top drawer, and clutter on top.
	_part_box(root, Vector3(0.34, 0.68, 0.3), Vector3(0.12, 0.03, 0.18), Color(0.86, 0.52, 0.58))
	_add_bottle(position + Vector3(0.0, 0.97, -0.5), Color(0.97, 0.96, 0.94), Color(0.66, 0.78, 0.9), 0.18, 0.04)
	_build_stuffed_bunny(position + Vector3(0.0, 0.97, 0.42), -1.1)


## Open toy chest against the right wall, toys heaped over the edge.
func _build_toy_chest(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "ToyChest")
	var wood := Color(0.6, 0.42, 0.3)
	_part_box(root, Vector3(0.0, 0.3, 0.0), Vector3(0.72, 0.6, 1.3), wood)
	_part_box(root, Vector3(0.0, 0.62, 0.0), Vector3(0.78, 0.05, 1.36), wood.darkened(0.12))
	# Lid propped open against the wall.
	var lid := _part_box(root, Vector3(0.3, 0.98, 0.0), Vector3(0.1, 0.72, 1.36), wood.lightened(0.08))
	lid.rotation.z = 0.22
	# Toys spilling out of the top.
	var spill: Array = [
		[Vector3(-0.08, 0.72, 0.38), Color(0.9, 0.46, 0.38)],
		[Vector3(0.05, 0.74, 0.02), Color(0.44, 0.64, 0.88)],
		[Vector3(-0.04, 0.78, -0.34), Color(0.95, 0.8, 0.4)],
	]
	for item: Array in spill:
		var offset: Vector3 = item[0]
		var tint: Color = item[1]
		_part_sphere(root, offset, Vector3(0.16, 0.13, 0.16), tint)
	# A ball that rolled out and stopped by the chest.
	_add_sphere(position + Vector3(-0.62, 0.14, 0.85), Vector3.ONE * 0.28, Color(0.86, 0.38, 0.34), self, "ToyBall")


## The corner fort: two chairs, a blanket roof, cushions and a torch inside.
func _build_blanket_fort(position: Vector3) -> void:
	var root := _prop_root(position, 0.35, "BlanketFort")
	var sheet := Color(0.74, 0.66, 0.84)
	# Chair backs holding the sheet up.
	for side in [-1.0, 1.0]:
		_part_box(root, Vector3(side * 0.78, 0.46, 0.0), Vector3(0.08, 0.92, 0.62), Color(0.54, 0.38, 0.28))
		for leg in [-1.0, 1.0]:
			_part_box(root, Vector3(side * 0.78, 0.23, leg * 0.26), Vector3(0.06, 0.46, 0.06), Color(0.46, 0.32, 0.24))
	# Sheet roof, sagging in the middle.
	_part_box(root, Vector3(0.0, 0.92, 0.0), Vector3(1.72, 0.05, 0.9), sheet)
	_part_box(root, Vector3(0.0, 0.86, 0.0), Vector3(1.1, 0.06, 0.74), sheet.darkened(0.08))
	# Side walls hanging to the floor, one tucked up like a doorway.
	_part_box(root, Vector3(0.0, 0.46, -0.46), Vector3(1.72, 0.9, 0.05), sheet.darkened(0.05))
	var flap := _part_box(root, Vector3(-0.6, 0.6, 0.45), Vector3(0.5, 0.62, 0.05), sheet.lightened(0.06))
	flap.rotation.x = 0.25
	# Cushions and a blanket on the floor inside.
	_add_floor_cushion(position + Vector3(-0.25, 0.0, 0.1), Color(0.66, 0.5, 0.78))
	_add_floor_cushion(position + Vector3(0.42, 0.0, -0.08), Color(0.9, 0.74, 0.5))
	_add_folded_blanket(position + Vector3(0.2, 0.02, 0.5), Vector3(0.5, 0.05, 0.36), Color(0.88, 0.8, 0.64), 0.4)
	# A torch left switched on inside, pointing at the roof.
	var torch := _prop_root(position + Vector3(-0.1, 0.06, -0.1), 0.9, "FortTorch")
	_part_cylinder(torch, Vector3(0.0, 0.03, 0.0), 0.035, 0.2, Color(0.3, 0.46, 0.66))
	var lens := _part_cylinder(torch, Vector3(0.0, 0.13, 0.0), 0.045, 0.03, Color(1.0, 0.86, 0.6))
	lens.name = "TorchLens"
	lens.material_override = _glow_material(Color(1.0, 0.84, 0.56), 2.2)


## Soft toy made from the shared sphere mesh.
func _build_stuffed_bunny(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "StuffedBunny")
	var fur := Color(0.9, 0.82, 0.78)
	_part_sphere(root, Vector3(0.0, 0.1, 0.0), Vector3(0.2, 0.2, 0.17), fur)
	_part_sphere(root, Vector3(0.0, 0.25, 0.0), Vector3(0.15, 0.15, 0.14), fur)
	for ear in [-1.0, 1.0]:
		var ear_mesh := _part_sphere(root, Vector3(ear * 0.05, 0.37, -0.01), Vector3(0.05, 0.16, 0.04), fur)
		ear_mesh.rotation.z = ear * 0.22
	_part_sphere(root, Vector3(0.0, 0.03, 0.1), Vector3(0.1, 0.07, 0.1), fur.darkened(0.06))


## Short glass of water, half full.
func _build_water_cup(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "WaterCup")
	_part_cylinder(root, Vector3(0.0, 0.045, 0.0), 0.038, 0.09, Color(0.86, 0.92, 0.95, 0.5))
	_part_cylinder(root, Vector3(0.0, 0.03, 0.0), 0.034, 0.055, Color(0.72, 0.86, 0.92, 0.75))


# --- Clutter -----------------------------------------------------------------

## Everyday mess, deliberately uneven: more toward the beds, thinning out
## toward the door. None of it has collision, so nobody trips on it.
func _build_floor_clutter() -> void:
	_add_toy_blocks(Vector3(-1.1, 0.0, -2.1))
	_add_toy_blocks(Vector3(1.6, 0.0, -1.2))
	_add_crayons(Vector3(-0.4, 0.03, -0.9))
	_add_drawing_on_floor(Vector3(-0.95, 0.03, -0.45), 0.5, Color(0.9, 0.56, 0.3))
	_add_drawing_on_floor(Vector3(0.35, 0.03, -2.25), -0.7, Color(0.4, 0.62, 0.86))
	_add_open_book(Vector3(1.05, 0.03, -2.9), 0.45, Color(0.86, 0.6, 0.35))
	_add_shoe_pair(Vector3(-1.75, 0.0, -3.4), Color(0.92, 0.62, 0.72), 1.1, 0.6)
	_add_shoe_pair(Vector3(2.9, 0.0, 0.4), Color(0.4, 0.5, 0.72), -0.5, 0.65)
	_build_stuffed_bunny(Vector3(-2.2, 0.0, -1.5), 2.2)
	_add_book_stack(Vector3(-3.3, 0.0, -0.4))
	_add_sphere(Vector3(3.6, 0.1, -3.1), Vector3(0.22, 0.2, 0.22), Color(0.5, 0.74, 0.56), self, "PlushBall")
	# Sock on her bed, a jumper on the end of mine.
	var sock := _add_detail_box(Vector3(-2.9, BED_TOP + 0.01, -3.4), Vector3(0.1, 0.02, 0.22), Color(0.86, 0.52, 0.58))
	sock.rotation.y = 0.9
	_add_folded_blanket(Vector3(2.5, BED_TOP, -3.45), Vector3(0.44, 0.05, 0.32), Color(0.86, 0.68, 0.46), -0.25)


# --- The memory object -------------------------------------------------------

## "I'm small again, hugging my bear." He is sitting up against my pillow,
## where a kid would leave him while they are still fighting sleep.
func _add_teddy_bear_prop() -> void:
	var mattress_top := MY_BED.y + BED_TOP * BED_SCALE
	var pillow_z := MY_BED.z - BED_HALF_LENGTH * BED_SCALE + 0.26
	var bear_center := Vector3(MY_BED.x + 0.2, mattress_top + 0.2, pillow_z + 0.35)
	var bear := _add_model("bear", Vector3(bear_center.x, mattress_top + 0.06, bear_center.z), Vector3(0.3, 0.34, 0.2), 0.25)
	if bear != null:
		bear.name = "MemoryTeddyBear"
	_add_focus_glow(bear_center + Vector3(0.0, 0.1, 0.0), 0.34)


# --- The Sister --------------------------------------------------------------

## She has just come in and sat down beside my bed. past_scene.gd walks her
## along _sister_waypoints; these keep her in the open floor between the beds.
func _place_sister_by_the_bed() -> void:
	if not is_instance_valid(_sister):
		return
	_sister.position = Vector3(1.35, 0.0, -2.7)
	_sister_waypoints = [
		Vector3(1.35, 0.0, -2.7),
		Vector3(0.1, 0.0, -2.0),
		Vector3(2.4, 0.0, -3.0),
	]
	_sister_waypoint_index = 0
	_sister_pause_remaining = 0.0
