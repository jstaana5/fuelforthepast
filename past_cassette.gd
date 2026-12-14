extends "res://past_scene.gd"
## Cassette memory: the Sister drives, the player rides in the passenger seat.
## The dialogue flow, countdown and HUD all come from past_scene.gd. This script
## only replaces the procedural room with the car interior authored in
## past_cassette.tscn and seats the Sister in it.

@onready var _car: Node3D = $Car
@onready var _driver_hip: Marker3D = $Car/DriverHip
@onready var _wheel_left_grip: Marker3D = $Car/SteeringWheel/LeftGrip
@onready var _deck_reach: Marker3D = $Car/CassetteDeck/DeckReach
@onready var _cassette_deck: Node3D = $Car/CassetteDeck
@onready var _deck_glow: OmniLight3D = $Car/CassetteDeck/GlowLight
@onready var _steering_wheel: Node3D = $Car/SteeringWheel

const ROAD_SPEED := 15.0
const ROAD_CENTER_X := -1.8
const ROAD_WIDTH := 7.2
const GROUND_Y := -0.32
## Scenery loops over this stretch of road, then respawns at the far end.
const SCENERY_NEAR_Z := 14.0
const SCENERY_LENGTH := 150.0

var _sister_skeleton: Skeleton3D
var _scenery: Array[Node3D] = []
var _wheel_rest := Transform3D.IDENTITY
var _drive_time := 0.0


func _build_room() -> void:
	_start_timer_if_run_directly()
	# The interior lives in the scene file; only the Sister is built in code.
	_add_sister()
	_seat_sister()
	_build_road_and_scenery()
	_add_car_details()


func _process(delta: float) -> void:
	super(delta)
	_drive_time += delta
	var step := ROAD_SPEED * delta
	for item in _scenery:
		item.position.z += step
		if item.position.z > SCENERY_NEAR_Z:
			item.position.z -= SCENERY_LENGTH
	# Tiny steering corrections around the wheel's own axis.
	var steer := sin(_drive_time * 0.6) * 0.02 + sin(_drive_time * 1.7) * 0.008
	_steering_wheel.transform = Transform3D(_wheel_rest.basis * Basis(Vector3.UP, steer), _wheel_rest.origin)


## The car never moves: the road scrolls in a shader and the roadside
## scenery slides past and wraps around.
func _build_road_and_scenery() -> void:
	var fields := MeshInstance3D.new()
	fields.name = "Fields"
	var fields_mesh := PlaneMesh.new()
	fields_mesh.size = Vector2(600.0, 600.0)
	fields.mesh = fields_mesh
	fields.position = Vector3(0.0, GROUND_Y - 0.02, -200.0)
	fields.material_override = _material(Color(0.62, 0.52, 0.24))
	add_child(fields)

	var road := MeshInstance3D.new()
	road.name = "Road"
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(ROAD_WIDTH, 400.0)
	road.mesh = road_mesh
	road.position = Vector3(ROAD_CENTER_X, GROUND_Y, -180.0)
	var road_material := ShaderMaterial.new()
	road_material.shader = load("res://shaders/scrolling_road.gdshader") as Shader
	road_material.set_shader_parameter("speed", ROAD_SPEED)
	road_material.set_shader_parameter("road_center_x", ROAD_CENTER_X)
	road_material.set_shader_parameter("road_width", ROAD_WIDTH)
	road.material_override = road_material
	add_child(road)

	# Shared meshes and materials for every tree, pole and fence post.
	var trunk_mesh := _cylinder_mesh(0.18, 2.2, 8)
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.0
	cone_mesh.bottom_radius = 1.6
	cone_mesh.height = 4.2
	cone_mesh.radial_segments = 10
	var trunk_material := _material(Color(0.36, 0.24, 0.16))
	var leaf_colors: Array[Color] = [Color(0.36, 0.42, 0.16), Color(0.5, 0.48, 0.18), Color(0.62, 0.42, 0.16)]
	for index in range(36):
		var side := -1.0 if index % 2 == 0 else 1.0
		var tree := Node3D.new()
		tree.name = "Tree"
		var x_offset := 7.0 + fmod(float(index) * 7.3, 18.0)
		var z := SCENERY_NEAR_Z - fmod(float(index) * 9.7, SCENERY_LENGTH)
		tree.position = Vector3(ROAD_CENTER_X + side * (ROAD_WIDTH * 0.5 + x_offset), GROUND_Y, z)
		tree.scale = Vector3.ONE * (0.8 + fmod(float(index) * 0.37, 0.7))
		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.1
		trunk.material_override = trunk_material
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		crown.material_override = _material(leaf_colors[index % leaf_colors.size()])
		if index % 3 == 0:
			crown.mesh = _unit_sphere_mesh()
			crown.scale = Vector3(3.0, 3.4, 3.0)
			crown.position.y = 3.6
		else:
			crown.mesh = cone_mesh
			crown.position.y = 3.9
		tree.add_child(crown)
		add_child(tree)
		_scenery.append(tree)

	var right_edge := ROAD_CENTER_X + ROAD_WIDTH * 0.5
	var pole_mesh := _cylinder_mesh(0.1, 7.0, 8)
	var wood := _material(Color(0.4, 0.28, 0.2))
	for index in range(5):
		var pole := Node3D.new()
		pole.name = "UtilityPole"
		pole.position = Vector3(right_edge + 2.6, GROUND_Y, SCENERY_NEAR_Z - index * 30.0)
		var post := MeshInstance3D.new()
		post.mesh = pole_mesh
		post.position.y = 3.5
		post.material_override = wood
		pole.add_child(post)
		var crossbar := MeshInstance3D.new()
		crossbar.mesh = _box_mesh(Vector3(1.6, 0.12, 0.12))
		crossbar.position.y = 6.5
		crossbar.material_override = wood
		pole.add_child(crossbar)
		add_child(pole)
		_scenery.append(pole)

	# Each fence post carries one 5 m rail, so 30 of them tile the loop exactly.
	var fence_post_mesh := _box_mesh(Vector3(0.1, 0.9, 0.1))
	var fence_rail_mesh := _box_mesh(Vector3(0.06, 0.08, 5.0))
	var fence_material := _material(Color(0.72, 0.6, 0.46))
	for index in range(30):
		var fence := Node3D.new()
		fence.name = "FencePost"
		fence.position = Vector3(right_edge + 1.4, GROUND_Y, SCENERY_NEAR_Z - index * 5.0)
		var post := MeshInstance3D.new()
		post.mesh = fence_post_mesh
		post.position.y = 0.45
		post.material_override = fence_material
		fence.add_child(post)
		for rail_height in [0.45, 0.8]:
			var rail := MeshInstance3D.new()
			rail.mesh = fence_rail_mesh
			rail.position = Vector3(0.0, rail_height, -2.5)
			rail.material_override = fence_material
			fence.add_child(rail)
		add_child(fence)
		_scenery.append(fence)

	# Far hills stay put; at that distance they barely move anyway.
	var hill_color := _material(Color(0.56, 0.44, 0.3))
	for index in range(5):
		var hill := MeshInstance3D.new()
		hill.name = "Hill"
		hill.mesh = _unit_sphere_mesh()
		hill.scale = Vector3(90.0 + index * 12.0, 22.0 + (index % 2) * 10.0, 40.0)
		hill.position = Vector3(-160.0 + index * 80.0, GROUND_Y - 4.0, -280.0 - (index % 3) * 25.0)
		hill.material_override = hill_color
		add_child(hill)


## Cosy clutter in the car, a soft glow on the cassette, dust in the sun,
## the hum of the road.
func _add_car_details() -> void:
	_wheel_rest = _steering_wheel.transform
	_pulse_light(_deck_glow, 0.3, 0.45, 1.8)
	var deck_position := _cassette_deck.global_position
	_add_focus_glow(deck_position + Vector3(0.0, 0.01, 0.03), 0.1)

	# Sunglasses and a folded map on the dashboard.
	var shades := _prop_root(_car.to_global(Vector3(0.42, 1.005, -0.86)), 0.25, "Sunglasses")
	for side in [-1.0, 1.0]:
		_part_cylinder(shades, Vector3(side * 0.033, 0.004, 0.0), 0.026, 0.006, Color(0.12, 0.08, 0.06))
	_part_box(shades, Vector3(0.0, 0.006, -0.005), Vector3(0.016, 0.004, 0.006), Color(0.7, 0.55, 0.3))
	var map := _prop_root(_car.to_global(Vector3(-0.05, 1.005, -0.95)), -0.15, "FoldedMap")
	_part_box(map, Vector3(0.0, 0.003, 0.0), Vector3(0.22, 0.006, 0.12), Color(0.9, 0.84, 0.68))
	_part_box(map, Vector3(0.03, 0.0065, 0.01), Vector3(0.12, 0.001, 0.015), Color(0.4, 0.6, 0.72))
	# A photo tucked into the passenger sun visor (look up).
	_add_detail_box(_car.to_global(Vector3(0.36, 1.352, -0.33)), Vector3(0.085, 0.003, 0.12), Color(0.86, 0.66, 0.5))

	_add_dust_motes(_car.to_global(Vector3(0.1, 1.0, -0.3)), Vector3(0.6, 0.3, 0.5), 14, Color(1.0, 0.86, 0.6), 0.008)
	_add_ambient_sound(_car.to_global(Vector3(0.0, 0.4, -1.0)), 0.012, 6.0)


## Lets you press F6 on this scene to test it: when no object was chosen in
## the present room, start the cassette countdown here. Debug builds only.
func _start_timer_if_run_directly() -> void:
	if OS.is_debug_build() and GameState.chosen_object.is_empty():
		GameState.start_past(scene_id)


func _seat_sister() -> void:
	if not is_instance_valid(_sister):
		return
	_sister_skeleton = _sister.find_child("Skeleton3D", true, false) as Skeleton3D
	if _sister_skeleton == null:
		push_error("The Sister has no Skeleton3D, so she cannot be seated.")
		return
	# She never walks in this scene, so take her out of physics entirely.
	_sister.collision_layer = 0
	_sister.collision_mask = 0
	_sister.set_physics_process(false)
	# The model faces +Z; the car faces -Z.
	_sister.global_rotation = Vector3(0.0, _car.global_rotation.y + PI, 0.0)
	_recolor_sister_outfit()

	# Drop her so her pelvis sits on the driver's seat.
	var pelvis_world := _bone_world_position("pelvis")
	_sister.global_position += _driver_hip.global_position - pelvis_world

	var forward := -_car.global_basis.z
	var down := -_car.global_basis.y
	var left := -_car.global_basis.x
	for side in ["l", "r"]:
		var outward := left if side == "l" else -left
		_aim_bone("thigh_" + side, "calf_" + side, forward + down * 0.12 + outward * 0.08)
		_aim_bone("calf_" + side, "foot_" + side, down + forward * 0.35)
		_aim_bone("foot_" + side, "ball_" + side, forward + down * 0.2)

	# One hand on the wheel, one on the tape deck.
	_reach_arm("l", _wheel_left_grip.global_position, down + left * 0.8)
	_reach_arm("r", _deck_reach.global_position, down + (-left) * 0.5)


## Cream knit top and denim, to match the reference mood.
func _recolor_sister_outfit() -> void:
	if _sister_top_material != null:
		_sister_top_material.albedo_color = Color(0.93, 0.83, 0.67)
		if _sister_body_material != null:
			_sister_body_material.set_shader_parameter("cloth_color", Color(0.93, 0.83, 0.67))
	if _sister_bottom_material != null:
		_sister_bottom_material.albedo_color = Color(0.25, 0.32, 0.47)
		if _sister_body_material != null:
			_sister_body_material.set_shader_parameter("pants_color", Color(0.25, 0.32, 0.47))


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
