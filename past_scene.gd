extends Node3D

@export var scene_id := "hairclip"

var _visit_finishing := false
var _clock_label: Label
var _player: CharacterBody3D
var _sister: CharacterBody3D
var _sister_visual_root: Node3D
var _sister_animation_player: AnimationPlayer
var _sister_waypoints: Array[Vector3] = []
var _sister_waypoint_index := 0
var _sister_pause_remaining := 0.0

const HEART_RATE_LABEL := preload("res://heart_rate.gd")
## Ambient loops are read from here when present, e.g. res://audio/ambience/hairclip.ogg.
const AMBIENCE_FOLDER := "res://audio/ambience/"
## Calm background music, one loop per memory: res://audio/music/<scene_id>.wav
## (made by tools/generate_music.py). The car memory has none; its tape is the music.
const MUSIC_FOLDER := "res://audio/music/"
const MUSIC_VOLUME_DB := -14.0
var _music: AudioStreamPlayer

# Shared resources so repeated props reuse one mesh/material instead of new ones.
var _material_cache := {}
var _mesh_cache := {}
var _soft_dot: GradientTexture2D

func _ready() -> void:
	GameState.story_flags["last_scene"] = scene_id
	_build_room()
	_start_background_music()
	_build_hud()
	GameState.time_up.connect(_on_time_up)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _run_visit()

func _run_visit() -> void:
	await Dialogue.show_lines(StoryData.SCENES[scene_id]["setting"])
	if not GameState.past_active:
		await _finish_visit()
		return
	await Dialogue.show_lines(StoryData.SCENES[scene_id]["sister_open"])

	if GameState.past_active:
		var opening_choice := await Dialogue.show_choices(StoryData.SCENES[scene_id]["choices"])
		if opening_choice >= 0 and GameState.past_active:
			var branch: Array = StoryData.SCENES[scene_id]["branches"][opening_choice]
			await Dialogue.show_lines(branch)

	await _run_conversation()
	if GameState.past_active and not _visit_finishing:
		await GameState.time_up
	await _finish_visit()

## Hub-style conversation: each round offers a few different ways to talk to her.
## Every approach is a short scene of its own with a follow-up choice, so a visit
## can go very differently depending on what you pick. Time can run out at any point.
func _run_conversation() -> void:
	var hub: Dictionary = StoryData.HUB[scene_id]
	var remaining: Array = StoryData.APPROACH_ORDER.duplicate()
	while GameState.past_active and not _visit_finishing and not remaining.is_empty():
		var offered: Array = remaining.duplicate()
		offered.shuffle()
		offered = offered.slice(0, 4)
		var labels: Array = []
		for key in offered:
			labels.append(StoryData.APPROACH_TITLES[key])
		var pick: int = await Dialogue.show_choices(labels, "What do you say to her?")
		if pick < 0 or not GameState.past_active:
			return
		var approach: String = offered[pick]
		remaining.erase(approach)
		var counts: Dictionary = GameState.story_flags.get("approach_counts", {})
		counts[approach] = int(counts.get(approach, 0)) + 1
		GameState.story_flags["approach_counts"] = counts
		var entry: Dictionary = hub[approach]
		await Dialogue.show_lines(entry["lines"])
		var follow: Array = entry["follow"]
		if follow.is_empty() or not GameState.past_active:
			continue
		var follow_pick: int = await Dialogue.show_choices(follow)
		if follow_pick < 0 or not GameState.past_active:
			return
		var chosen: String = follow[follow_pick]
		var narrated := chosen.begins_with("(")
		await Dialogue.say("" if narrated else "You", chosen.trim_prefix("(").trim_suffix(")") if narrated else chosen)
		await Dialogue.show_lines(entry["replies"][follow_pick])

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# Drawn first inside the HUD layer, so the timer and heart rate sit on top.
	_add_vignette(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(180, 54)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.72)
	style.set_corner_radius_all(8)
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	panel.add_child(rows)

	_clock_label = Label.new()
	_clock_label.text = "00:00"
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock_label.custom_minimum_size = Vector2(180, 44)
	_clock_label.add_theme_font_size_override("font_size", 26)
	rows.add_child(_clock_label)

	var heart_label: Label = HEART_RATE_LABEL.new()
	heart_label.text = "♥ %d BPM" % int(GameState.heart_rate)
	heart_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heart_label.add_theme_font_size_override("font_size", 18)
	heart_label.add_theme_color_override("font_color", Color(1.0, 0.74, 0.7))
	rows.add_child(heart_label)

func _process(_delta: float) -> void:
	if not is_instance_valid(_clock_label):
		return
	var seconds := maxi(0, ceili(GameState.past_time_left)) if GameState.past_active else 0
	_clock_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]

func _physics_process(delta: float) -> void:
	if not GameState.past_active or not is_instance_valid(_sister):
		return
	match scene_id:
		"sweater":
			_chase_player(delta)
		"painting":
			_face_sister_toward(Vector3(0.3, 0.0, -4.4), delta)
			_set_sister_animation("idle")
		"hairclip", "teddy_bear", "letter":
			_patrol_sister(delta)

func _chase_player(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	var direction := _player.global_position - _sister.global_position
	direction.y = 0.0
	if direction.length() > 1.25:
		_move_sister(direction, 4.2, delta)
		_set_sister_animation("run")
	else:
		_sister.velocity = Vector3.ZERO
		_sister.move_and_slide()
		_face_sister_toward(_player.global_position, delta)
		_set_sister_animation("idle")

func _patrol_sister(delta: float) -> void:
	if _sister_waypoints.is_empty():
		return
	if _sister_pause_remaining > 0.0:
		_sister_pause_remaining = maxf(0.0, _sister_pause_remaining - delta)
		_sister.velocity = Vector3.ZERO
		_sister.move_and_slide()
		_set_sister_animation("idle")
		return
	var target := _sister_waypoints[_sister_waypoint_index]
	var direction := target - _sister.global_position
	direction.y = 0.0
	if direction.length() < 0.28:
		_sister_waypoint_index = (_sister_waypoint_index + 1) % _sister_waypoints.size()
		_sister_pause_remaining = 0.8
		_sister.velocity = Vector3.ZERO
		_sister.move_and_slide()
		_set_sister_animation("idle")
	else:
		_move_sister(direction, 1.0, delta)
		_set_sister_animation("walk")

func _move_sister(direction: Vector3, speed: float, delta: float) -> void:
	var move_direction := direction.normalized()
	_sister.velocity = move_direction * speed
	_sister.move_and_slide()
	_face_sister_toward(_sister.global_position + move_direction, delta)
	if is_instance_valid(_sister_visual_root):
		_sister_visual_root.rotation.x = lerp_angle(_sister_visual_root.rotation.x, -0.06, delta * 4.0)

func _face_sister_toward(target: Vector3, delta: float) -> void:
	var direction := target - _sister.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.001:
		return
	var target_rotation := atan2(direction.x, direction.z)
	_sister.rotation.y = lerp_angle(_sister.rotation.y, target_rotation, minf(1.0, delta * 8.0))
	if is_instance_valid(_sister_visual_root):
		_sister_visual_root.rotation.x = lerp_angle(_sister_visual_root.rotation.x, 0.0, delta * 4.0)

func _set_sister_animation(animation_name: StringName) -> void:
	if is_instance_valid(_sister_animation_player) and _sister_animation_player.current_animation != animation_name:
		_sister_animation_player.play(animation_name)

func _on_time_up() -> void:
	if _visit_finishing:
		return
	Dialogue.interrupt()

func _finish_visit() -> void:
	if _visit_finishing:
		return
	_visit_finishing = true
	await Dialogue.play("%s_close%d" % [scene_id, randi_range(1, 3)])
	await Dialogue.show_lines(StoryData.SCENES[scene_id]["end_line"])
	GameState.past_active = false
	GameState.story_flags["just_returned"] = true
	_fade_out_music(1.6)
	await Fader.change_scene("res://present_room.tscn")

func _build_room() -> void:
	# Debug only: lets you press F6 on a past scene to test it on its own.
	if OS.is_debug_build() and GameState.chosen_object.is_empty():
		GameState.start_past(scene_id)
	_add_light()
	_add_floor_and_walls()
	match scene_id:
		"hairclip":
			_build_kitchen()
		"sweater":
			_build_sweater_room()
		"painting":
			_build_painting_room()
		"teddy_bear":
			_build_nursery()
		"cassette":
			_build_car()
		"letter":
			_build_desk_room()
	if scene_id != "cassette":
		_add_sister()
		_add_player()
	_add_memory_details()

func _add_light() -> void:
	var background_color := Color(0.09, 0.055, 0.035)
	var ambient_color := Color(1.0, 0.77, 0.58)
	var ambient_energy := 0.62
	var key_color := Color(1.0, 0.84, 0.66)
	var key_energy := 0.8
	match scene_id:
		"hairclip":
			background_color = Color(0.28, 0.16, 0.08)
			ambient_color = Color(1.0, 0.82, 0.62)
			ambient_energy = 0.82
			key_color = Color(1.0, 0.78, 0.52)
			key_energy = 1.05
		"sweater":
			background_color = Color(0.22, 0.12, 0.08)
			ambient_color = Color(1.0, 0.78, 0.60)
			ambient_energy = 0.75
			key_color = Color(1.0, 0.70, 0.45)
			key_energy = 0.55
		"teddy_bear":
			background_color = Color(0.12, 0.10, 0.20)
			ambient_color = Color(1.0, 0.76, 0.66)
			ambient_energy = 0.68
			key_color = Color(1.0, 0.68, 0.46)
			key_energy = 0.48
		"painting":
			# Rainy afternoon: cool overcast sky outside, warm indoor lamp glow.
			background_color = Color(0.55, 0.52, 0.46)
			ambient_color = Color(1.0, 0.92, 0.80)
			ambient_energy = 0.8
			key_color = Color(1.0, 0.80, 0.56)
			key_energy = 0.85
		"letter":
			background_color = Color(0.31, 0.19, 0.1)
			ambient_color = Color(1.0, 0.78, 0.55)
			ambient_energy = 0.72
			key_color = Color(1.0, 0.72, 0.43)
			key_energy = 0.85

	var world := WorldEnvironment.new()
	var room_environment := Environment.new()
	room_environment.background_mode = Environment.BG_COLOR
	room_environment.background_color = background_color
	room_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room_environment.ambient_light_color = ambient_color
	room_environment.ambient_light_energy = ambient_energy
	room_environment.glow_enabled = true
	# Memory look: soft bloom on bright spots, slightly muted warm colour,
	# and fog that darkens the far corners of the room.
	room_environment.glow_intensity = 0.75
	room_environment.glow_bloom = 0.06
	room_environment.glow_hdr_threshold = 0.85
	room_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	room_environment.adjustment_enabled = true
	room_environment.adjustment_contrast = 0.96
	room_environment.adjustment_saturation = 0.92
	room_environment.fog_enabled = true
	room_environment.fog_light_color = ambient_color.darkened(0.45).lerp(background_color, 0.3)
	room_environment.fog_density = 0.03
	world.environment = room_environment
	# Far edges of the room soften; the Sister and nearby objects stay sharp.
	var memory_camera := CameraAttributesPractical.new()
	memory_camera.dof_blur_far_enabled = true
	memory_camera.dof_blur_far_distance = 8.0
	memory_camera.dof_blur_far_transition = 5.0
	memory_camera.dof_blur_amount = 0.05
	world.camera_attributes = memory_camera
	add_child(world)

	var ambient := DirectionalLight3D.new()
	# Low, amber key light. No shadows: the closed room would block it entirely.
	ambient.rotation_degrees = Vector3(-30, 30, 0)
	ambient.light_energy = key_energy
	ambient.light_color = key_color.lerp(Color(1.0, 0.7, 0.42), 0.25)
	add_child(ambient)

## Places a furniture model at real-world size. `base` is the middle of the
## footprint on the floor (or on the surface it stands on), `size` is the final
## width x height x depth in metres. A zero component keeps the model's own
## proportions, so a chair can be fixed by height alone. The model is measured at
## runtime, so it never sinks into the floor or floats above it.
func _add_model(asset_name: String, base: Vector3, size: Vector3, rotation_y: float = 0.0) -> Node3D:
	var packed_scene := load("res://assets/furniture/%s.glb" % asset_name) as PackedScene
	if packed_scene == null:
		push_error("Could not load furniture model '%s'." % asset_name)
		return null
	var instance := packed_scene.instantiate() as Node3D
	if instance == null:
		return null
	var bounds := _model_bounds(instance, Transform3D.IDENTITY)
	if bounds.size.x <= 0.0001 or bounds.size.y <= 0.0001 or bounds.size.z <= 0.0001:
		push_error("Furniture model '%s' has no measurable mesh." % asset_name)
		return null
	var ratios := Vector3(
		size.x / bounds.size.x if size.x > 0.0 else 0.0,
		size.y / bounds.size.y if size.y > 0.0 else 0.0,
		size.z / bounds.size.z if size.z > 0.0 else 0.0)
	var given := 0.0
	var count := 0
	for ratio in [ratios.x, ratios.y, ratios.z]:
		if ratio > 0.0:
			given += ratio
			count += 1
	var fallback := given / maxf(count, 1)
	var fitted := Vector3(
		ratios.x if ratios.x > 0.0 else fallback,
		ratios.y if ratios.y > 0.0 else fallback,
		ratios.z if ratios.z > 0.0 else fallback)
	var anchor := Node3D.new()
	anchor.name = asset_name
	anchor.position = base
	anchor.rotation.y = rotation_y
	instance.scale = fitted
	var centre := bounds.get_center()
	instance.position = Vector3(-centre.x, -bounds.position.y, -centre.z) * fitted
	anchor.add_child(instance)
	add_child(anchor)
	return anchor

func _model_bounds(node: Node3D, to_root: Transform3D) -> AABB:
	var result := AABB()
	var has_result := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result = to_root * (node as MeshInstance3D).mesh.get_aabb()
		has_result = true
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := _model_bounds(child as Node3D, to_root * (child as Node3D).transform)
			if child_bounds.size != Vector3.ZERO:
				result = child_bounds if not has_result else result.merge(child_bounds)
				has_result = true
	return result

func _add_asset_centered(asset_name: String, center: Vector3, scale: float, local_center: Vector3, rotation_y: float = 0.0) -> Node3D:
	var asset_path := "res://assets/furniture/%s.glb" % asset_name
	var packed_scene := load(asset_path) as PackedScene
	if packed_scene == null:
		push_error("Could not load furniture model '%s'." % asset_path)
		return null
	var instance := packed_scene.instantiate() as Node3D
	if instance == null:
		push_error("Furniture model '%s' did not produce a Node3D." % asset_path)
		return null
	instance.position = center - local_center * scale
	instance.scale = Vector3.ONE * scale
	instance.rotation.y = rotation_y
	instance.name = asset_name
	add_child(instance)
	return instance

func _add_floor_and_walls() -> void:
	var floor_color := Color(0.18, 0.12, 0.08)
	var wall_color := Color(0.72, 0.68, 0.58)
	match scene_id:
		"hairclip":
			floor_color = Color(0.28, 0.18, 0.11)
			wall_color = Color(0.78, 0.76, 0.70)
		"sweater":
			floor_color = Color(0.36, 0.23, 0.14)
			wall_color = Color(0.86, 0.62, 0.50)
		"painting":
			floor_color = Color(0.45, 0.31, 0.18)
			wall_color = Color(0.78, 0.80, 0.62)
		"teddy_bear":
			floor_color = Color(0.32, 0.23, 0.20)
			wall_color = Color(0.68, 0.56, 0.73)
		"letter":
			floor_color = Color(0.3, 0.2, 0.12)
			wall_color = Color(0.76, 0.59, 0.4)
	_add_box(Vector3(0, -0.12, 0), Vector3(12, 0.24, 12), floor_color)
	if scene_id == "cassette":
		_add_box(Vector3(-4.5, 3.1, -6), Vector3(3.0, 6.2, 0.18), Color(0.72, 0.68, 0.58))
		_add_box(Vector3(4.5, 3.1, -6), Vector3(3.0, 6.2, 0.18), Color(0.72, 0.68, 0.58))
	else:
		_add_box(Vector3(0, 1.6, -6), Vector3(12, 3.2, 0.18), wall_color)
	if scene_id != "cassette":
		_add_box(Vector3(-6, 1.6, 0), Vector3(0.18, 3.2, 12), wall_color)
		_add_box(Vector3(6, 1.6, 0), Vector3(0.18, 3.2, 12), wall_color)
		_add_box(Vector3(0, 1.6, 6), Vector3(12, 3.2, 0.18), wall_color)
		_add_box(Vector3(0, 3.28, 0), Vector3(12, 0.16, 12), wall_color.darkened(0.08))
	_add_box(Vector3(0, 0.08, -5.84), Vector3(11.6, 0.18, 0.12), Color(0.35, 0.22, 0.14))
	_add_box(Vector3(-5.84, 0.08, 0), Vector3(0.12, 0.18, 11.6), Color(0.35, 0.22, 0.14))
	_add_box(Vector3(5.84, 0.08, 0), Vector3(0.12, 0.18, 11.6), Color(0.35, 0.22, 0.14))
	if scene_id != "cassette":
		_add_wood_floor()

func _add_player() -> void:
	var player_scene := load("res://player.tscn") as PackedScene
	if player_scene == null:
		push_error("Could not load the player scene for past memory '%s'." % scene_id)
		return
	var player := player_scene.instantiate() as CharacterBody3D
	if player == null:
		push_error("The player scene did not produce a CharacterBody3D.")
		return
	if scene_id == "cassette":
		player.position = Vector3(1.0, 0.45, -2.0)
		player.rotation.y = PI / 2.0
	else:
		player.position = Vector3(0.0, 0.2, 4.0)
	add_child(player)
	_player = player

func _add_sister() -> void:
	var sister := CharacterBody3D.new()
	_sister = sister
	sister.name = "Sister"
	sister.collision_layer = 2
	sister.collision_mask = 1
	match scene_id:
		"hairclip":
			# Walks a loop around the dining table, never through it.
			sister.position = Vector3(-1.4, 0.0, -3.0)
			_sister_waypoints = [
				Vector3(-1.4, 0.0, -3.0),
				Vector3(-1.4, 0.0, 0.4),
				Vector3(2.5, 0.0, 0.4),
				Vector3(2.5, 0.0, -3.0),
			]
		"sweater":
			sister.position = Vector3(2.35, 0.0, -1.5)
		"painting":
			sister.position = Vector3(0.5, 0.0, -3.4)
		"teddy_bear":
			sister.position = Vector3(0.5, 0.0, -2.4)
			_sister_waypoints = [
				Vector3(0.6, 0.0, -2.4),
				Vector3(2.3, 0.0, -2.8),
				Vector3(2.1, 0.0, -4.2),
			]
		"letter":
			sister.position = Vector3(0.0, 0.0, -2.4)
			_sister_waypoints = [
				Vector3(0.0, 0.0, -2.4),
				Vector3(2.2, 0.0, -2.6),
				Vector3(3.2, 0.0, -3.7),
			]
		"cassette":
			sister.position = Vector3(-1.0, 0.4, -2.0)
			sister.rotation.y = PI / 2.0
	_sister_waypoint_index = 0
	_sister_pause_remaining = 0.0
	var collision_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.19
	capsule.height = 1.68
	collision_shape.shape = capsule
	collision_shape.position.y = capsule.height * 0.5
	sister.add_child(collision_shape)
	add_child(sister)
	var visual_root := Node3D.new()
	visual_root.name = "VisualRoot"
	sister.add_child(visual_root)
	_sister_visual_root = visual_root

	var character_scene := load("res://assets/characters/sister/Superhero_Female_FullBody.gltf") as PackedScene
	if character_scene == null:
		push_error("Could not load the Sister character model.")
		return
	var character := character_scene.instantiate() as Node3D
	if character == null:
		push_error("The Sister character model did not produce a Node3D.")
		return
	character.name = "BaseCharacter"
	character.scale = Vector3.ONE * 0.95
	visual_root.add_child(character)
	_pose_sister(character)
	_add_sister_outfit(character)

	var hair_scene := load("res://assets/characters/sister/Hair_Long.gltf") as PackedScene
	if hair_scene == null:
		push_error("Could not load the Sister hairstyle.")
	else:
		var hair := hair_scene.instantiate() as Node3D
		if hair == null:
			push_error("The Sister hairstyle did not produce a Node3D.")
		else:
			hair.name = "LongHair"
			character.add_child(hair)
			_tint_sister_hair(hair)
	_add_sister_idle_animation(sister)

func _pose_sister(character: Node3D) -> void:
	var skeleton := character.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		push_error("The Sister character model has no Skeleton3D.")
		return
	for bone_name in ["upperarm_l", "upperarm_r"]:
		var bone_index: int = skeleton.find_bone(bone_name)
		if bone_index < 0:
			push_error("The Sister character skeleton is missing bone '%s'." % bone_name)
			return
		skeleton.set_bone_pose_rotation(bone_index, Quaternion(Vector3.RIGHT, -1.2))
	skeleton.force_update_all_bone_transforms()

## Per-memory outfit: [sweater, leggings, hair]. Everything is soft and warm.
const SISTER_OUTFITS := {
	"hairclip": [Color(0.93, 0.78, 0.55), Color(0.36, 0.30, 0.30), Color(0.30, 0.18, 0.12)],
	"sweater": [Color(0.86, 0.60, 0.45), Color(0.38, 0.30, 0.34), Color(0.28, 0.17, 0.12)],
	"painting": [Color(0.95, 0.88, 0.70), Color(0.45, 0.36, 0.30), Color(0.32, 0.20, 0.13)],
	"teddy_bear": [Color(0.96, 0.82, 0.78), Color(0.55, 0.40, 0.40), Color(0.30, 0.18, 0.12)],
	"cassette": [Color(0.93, 0.83, 0.67), Color(0.25, 0.32, 0.47), Color(0.30, 0.18, 0.12)],
	"letter": [Color(0.78, 0.52, 0.38), Color(0.34, 0.28, 0.28), Color(0.28, 0.17, 0.12)],
}
var _sister_top_material: StandardMaterial3D
var _sister_bottom_material: StandardMaterial3D
var _sister_body_material: ShaderMaterial

func _add_sister_outfit(character: Node3D) -> void:
	var skeleton := character.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	var outfit: Array = SISTER_OUTFITS.get(scene_id, SISTER_OUTFITS["hairclip"])
	_sister_top_material = _material(outfit[0])
	_sister_top_material.roughness = 1.0
	_sister_bottom_material = _material(outfit[1])
	_sister_bottom_material.roughness = 1.0
	var sock_material := _material(Color(0.95, 0.90, 0.82))
	# [bone, child, radius, material, extend-down]. Shapes ride on the bones, so
	# seated and walking poses both keep their clothes.
	var segments := [
		["pelvis", "spine_03", 0.17, _sister_top_material, 0.1],
		["spine_03", "neck_01", 0.145, _sister_top_material, 0.0],
		["clavicle_l", "upperarm_l", 0.062, _sister_top_material, 0.0],
		["clavicle_r", "upperarm_r", 0.062, _sister_top_material, 0.0],
		["upperarm_l", "lowerarm_l", 0.062, _sister_top_material, 0.0],
		["upperarm_r", "lowerarm_r", 0.062, _sister_top_material, 0.0],
		["lowerarm_l", "hand_l", 0.056, _sister_top_material, 0.0],
		["lowerarm_r", "hand_r", 0.056, _sister_top_material, 0.0],
		["thigh_l", "calf_l", 0.088, _sister_bottom_material, 0.06],
		["thigh_r", "calf_r", 0.088, _sister_bottom_material, 0.06],
		["calf_l", "foot_l", 0.066, _sister_bottom_material, 0.0],
		["calf_r", "foot_r", 0.066, _sister_bottom_material, 0.0],
		["foot_l", "ball_l", 0.058, sock_material, 0.03],
		["foot_r", "ball_r", 0.058, sock_material, 0.03],
	]
	_recolor_body_underwear(character)
	for seg in segments:
		_attach_cloth(skeleton, seg[0], seg[1], seg[2], seg[3], seg[4])

## The base model ships with a dark undergarment painted into its skin texture,
## and bare legs. The shader paints full-length trousers onto the legs, a top
## over the torso, and socks on the feet, so no skin shows through gaps between
## the cloth shapes in any pose. Regions are picked by each vertex's rest-pose
## (T-pose) position, baked into the vertex colour, so seated poses keep them.
func _recolor_body_underwear(character: Node3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D skin_texture : source_color, filter_linear_mipmap;
uniform vec4 cloth_color : source_color;
uniform vec4 pants_color : source_color;
uniform vec4 sock_color : source_color;
varying float rest_y;
varying float rest_x;
void vertex() {
	rest_y = COLOR.r * 2.0;
	rest_x = COLOR.g;
}
void fragment() {
	vec3 tex = texture(skin_texture, UV).rgb;
	float luma = dot(tex, vec3(0.299, 0.587, 0.114));
	float knit = 0.94 + 0.06 * sin(UV.y * 900.0);
	// Trousers from the waist down to the ankle; socks below that.
	float is_pants = 1.0 - smoothstep(0.99, 1.01, rest_y);
	float is_sock = 1.0 - smoothstep(0.15, 0.165, rest_y);
	// The top: whole torso, plus anything dark left on the chest or shoulders.
	float torso = (1.0 - smoothstep(0.20, 0.22, rest_x)) * (1.0 - smoothstep(1.36, 1.39, rest_y));
	float dark = (1.0 - smoothstep(0.12, 0.30, luma)) * (1.0 - smoothstep(1.40, 1.46, rest_y));
	float is_top = max(torso, dark) * (1.0 - is_pants);
	vec3 color = mix(tex, cloth_color.rgb * knit, is_top);
	color = mix(color, pants_color.rgb * knit, is_pants);
	color = mix(color, sock_color.rgb, is_sock);
	ALBEDO = color;
	ROUGHNESS = mix(0.9, 1.0, max(is_top, is_pants));
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("skin_texture", load("res://assets/characters/sister/T_Superhero_Female_Dark_BaseColor.png"))
	material.set_shader_parameter("cloth_color", _sister_top_material.albedo_color)
	material.set_shader_parameter("pants_color", _sister_bottom_material.albedo_color)
	material.set_shader_parameter("sock_color", Color(0.95, 0.90, 0.82))
	_sister_body_material = material
	for node in character.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.name == "Superhero_Female":
			mesh_instance.mesh = _with_rest_position_colors(mesh_instance.mesh)
			mesh_instance.material_override = material
		elif mesh_instance.name == "Eyebrows":
			var brow := _material(Color(0.22, 0.13, 0.09))
			mesh_instance.material_override = brow

## Copy of the body mesh with rest height (r = y / 2) and distance from the
## centre line (g = |x|) in the vertex colour, for the outfit shader.
func _with_rest_position_colors(source: Mesh) -> Mesh:
	var array_mesh := source as ArrayMesh
	if array_mesh == null or array_mesh.get_surface_count() == 0:
		return source
	var result := ArrayMesh.new()
	for surface in array_mesh.get_surface_count():
		var arrays := array_mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		colors.resize(vertices.size())
		for i in vertices.size():
			colors[i] = Color(clampf(vertices[i].y * 0.5, 0.0, 1.0), clampf(absf(vertices[i].x), 0.0, 1.0), 0.0, 1.0)
		arrays[Mesh.ARRAY_COLOR] = colors
		# Keep the custom-channel layout and bone-weight count of the original.
		# 4 custom channels x 3 format bits each, starting at ARRAY_FORMAT_CUSTOM_BASE.
		var custom_bits: int = 0xFFF << Mesh.ARRAY_FORMAT_CUSTOM_BASE
		var flags: int = array_mesh.surface_get_format(surface) & (custom_bits | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		result.add_surface_from_arrays(array_mesh.surface_get_primitive_type(surface), arrays, [], {}, flags)
		result.surface_set_material(surface, array_mesh.surface_get_material(surface))
	return result

func _attach_cloth(skeleton: Skeleton3D, bone_name: String, child_name: String, radius: float, material: StandardMaterial3D, extend: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	var child := skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		return
	var bone_rest := skeleton.get_bone_global_rest(bone)
	var local_vector: Vector3 = bone_rest.basis.inverse() * (skeleton.get_bone_global_rest(child).origin - bone_rest.origin)
	var length := local_vector.length()
	if length < 0.001:
		return
	var direction := local_vector / length
	var attachment := BoneAttachment3D.new()
	attachment.name = "Cloth_" + bone_name
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length + extend + radius * 1.2
	mesh.radial_segments = 20
	mesh.rings = 6
	var cloth := MeshInstance3D.new()
	cloth.mesh = mesh
	cloth.material_override = material
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Capsule's long axis is +Y; rotate it onto the bone direction.
	var up := Vector3.UP
	var axis := up.cross(direction)
	var basis := Basis.IDENTITY
	if axis.length() > 0.0001:
		basis = Basis(axis.normalized(), up.angle_to(direction))
	elif direction.y < 0.0:
		basis = Basis(Vector3.RIGHT, PI)
	cloth.transform = Transform3D(basis, direction * (length * 0.5 + extend * -0.0))
	attachment.add_child(cloth)

func _tint_sister_hair(hair: Node3D) -> void:
	var outfit: Array = SISTER_OUTFITS.get(scene_id, SISTER_OUTFITS["hairclip"])
	var hair_material := StandardMaterial3D.new()
	hair_material.albedo_color = outfit[2]
	hair_material.roughness = 0.85
	hair_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for node in hair.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = hair_material

func _add_sister_idle_animation(sister: CharacterBody3D) -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.root_node = NodePath("..")
	sister.add_child(player)
	var idle := Animation.new()
	idle.length = 2.0
	idle.loop_mode = Animation.LOOP_LINEAR
	var idle_track := idle.add_track(Animation.TYPE_VALUE)
	idle.track_set_path(idle_track, NodePath("VisualRoot:position"))
	idle.track_set_interpolation_type(idle_track, Animation.INTERPOLATION_LINEAR)
	idle.track_insert_key(idle_track, 0.0, Vector3.ZERO)
	idle.track_insert_key(idle_track, 1.0, Vector3(0.0, 0.018, 0.0))
	idle.track_insert_key(idle_track, 2.0, Vector3.ZERO)
	var walk := _make_sister_motion_animation("walk", 0.72, 0.035, 0.018)
	var run := _make_sister_motion_animation("run", 0.42, 0.075, 0.045)
	var library := AnimationLibrary.new()
	library.add_animation("idle", idle)
	library.add_animation("walk", walk)
	library.add_animation("run", run)
	player.add_animation_library("", library)
	_sister_animation_player = player
	player.play("idle")

func _make_sister_motion_animation(animation_name: String, duration: float, bob_height: float, sway_angle: float) -> Animation:
	var animation := Animation.new()
	animation.length = duration
	animation.loop_mode = Animation.LOOP_LINEAR
	var position_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(position_track, NodePath("VisualRoot:position"))
	animation.track_set_interpolation_type(position_track, Animation.INTERPOLATION_LINEAR)
	animation.track_insert_key(position_track, 0.0, Vector3.ZERO)
	animation.track_insert_key(position_track, duration * 0.25, Vector3(0.0, bob_height, 0.0))
	animation.track_insert_key(position_track, duration * 0.5, Vector3.ZERO)
	animation.track_insert_key(position_track, duration * 0.75, Vector3(0.0, bob_height, 0.0))
	animation.track_insert_key(position_track, duration, Vector3.ZERO)
	var sway_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(sway_track, NodePath("VisualRoot:rotation:z"))
	animation.track_set_interpolation_type(sway_track, Animation.INTERPOLATION_LINEAR)
	animation.track_insert_key(sway_track, 0.0, 0.0)
	animation.track_insert_key(sway_track, duration * 0.25, sway_angle)
	animation.track_insert_key(sway_track, duration * 0.5, 0.0)
	animation.track_insert_key(sway_track, duration * 0.75, -sway_angle)
	animation.track_insert_key(sway_track, duration, 0.0)
	return animation

func _add_sphere(position: Vector3, scale: Vector3, color: Color, parent: Node3D, part_name: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = _unit_sphere_mesh()
	part.scale = scale
	part.position = position
	part.material_override = _material(color)
	parent.add_child(part)
	return part

func _build_kitchen() -> void:
	# Counter run along the back wall: 92 cm worktop, 60 cm deep, 35 cm wall units.
	var counter_z := -5.6
	_add_model("kitchenCabinet", Vector3(-4.375, 0.0, counter_z), Vector3(1.05, 0.92, 0.62))
	_add_model("kitchenSink", Vector3(-3.325, 0.0, counter_z), Vector3(1.05, 0.92, 0.62))
	_add_model("kitchenStove", Vector3(-2.275, 0.0, counter_z), Vector3(1.05, 0.92, 0.62))
	_add_model("kitchenCabinetUpper", Vector3(-4.375, 1.5, -5.73), Vector3(1.05, 0.7, 0.36))
	_add_model("kitchenCabinetUpper", Vector3(-3.325, 1.5, -5.73), Vector3(1.05, 0.7, 0.36))
	_add_model("kitchenFridge", Vector3(-1.2, 0.0, -5.5), Vector3(0.8, 1.85, 0.72))
	# Dining table: 75 cm high, seats at 45 cm.
	_add_model("rugRectangle", Vector3(0.5, 0.0, -1.9), Vector3(2.8, 0.0, 2.0))
	_add_model("table", Vector3(0.5, 0.0, -1.9), Vector3(1.4, 0.75, 0.9))
	_add_model("chair", Vector3(0.1, 0.0, -0.95), Vector3(0.45, 0.9, 0.45), 0.0)
	_add_model("chair", Vector3(0.9, 0.0, -2.85), Vector3(0.45, 0.9, 0.45), PI)
	_add_model("lampSquareTable", Vector3(-4.7, 0.92, -5.55), Vector3(0.22, 0.42, 0.22))
	var window_position := Vector3(2.1, 2.1, -5.82)
	var window_size := Vector2(2.4, 1.3)
	_add_window(window_position, window_size, Color(0.52, 0.64, 0.80))
	_add_sun_in_window(window_position)
	_add_curtains(window_position, window_size, Color(0.86, 0.80, 0.68), false)
	_add_string_lights(-2.4, 2.8, 3.0, -1.9, Color(1.0, 0.72, 0.36))
	_add_plant(Vector3(3.3, 1.45, -5.52), 0.85)
	_add_box(Vector3(-3.8, 2.45, -5.84), Vector3(3.2, 0.05, 0.04), Color(0.71, 0.42, 0.28))
	_add_box(Vector3(0.0, 0.01, 5.0), Vector3(1.0, 0.02, 0.5), Color(0.40, 0.22, 0.14))
	# Tile splashback between the worktop and the wall units.
	for row in range(2):
		for column in range(7):
			var tile_color := Color(0.93, 0.87, 0.74) if (row + column) % 2 == 0 else Color(0.86, 0.78, 0.64)
			_add_detail_box(Vector3(-4.675 + column * 0.45, 1.07 + row * 0.2, -5.89), Vector3(0.43, 0.19, 0.03), tile_color)
	_add_flower_vase(Vector3(0.05, 0.75, -1.85))
	_add_fruit_bowl(Vector3(0.95, 0.75, -1.9))
	_add_wall_frame(Vector3(-0.2, 2.0, -5.84), Color(0.45, 0.25, 0.14))
	_add_kettle(Vector3(-2.275, 0.92, -5.55))

func _build_sweater_room() -> void:
	_add_bed(Vector3(-3.0, 0.0, -3.7), Color(0.42, 0.28, 0.48))
	_add_asset_centered("desk", Vector3(0.4, 0.0, -4.0), 2.2, Vector3(0.36, 0.19, -0.19))
	_add_asset_centered("chairDesk", Vector3(0.45, 0.0, -2.95), 2.0, Vector3(0.072, 0.21, -0.06), PI)
	_add_asset_centered("bookcaseOpen", Vector3(4.65, 0.0, -4.8), 1.8, Vector3(0.2, 0.44, -0.125))
	_add_asset_centered("lampSquareTable", Vector3(0.45, 0.83, -4.0), 2.0, Vector3(0.12, 0.145, -0.06))
	_add_asset_centered("rugRectangle", Vector3(-1.1, 0.015, 0.3), 2.1, Vector3(0.785, 0.005, -0.46))
	var night_window := Vector3(-3.8, 2.3, -5.82)
	var window_size := Vector2(2.2, 1.5)
	_add_window(night_window, window_size, Color(0.12, 0.12, 0.27))
	_add_moon_and_stars(night_window)
	_add_curtains(night_window, window_size, Color(0.36, 0.22, 0.43))
	_add_string_lights(-4.9, 4.9, 3.55, -5.62, Color(1.0, 0.68, 0.28))
	_build_open_wardrobe(Vector3(2.8, 0.0, -4.55))
	_add_wall_record(Vector3(1.45, 2.52, -5.78))
	_add_wall_poster(Vector3(0.1, 2.45, -5.78), Color(0.38, 0.27, 0.54), Color(0.94, 0.62, 0.43))
	_add_plant(Vector3(1.35, 0.68, -3.9), 0.65)
	_add_book_stack(Vector3(0.0, 0.55, -3.85))
	_add_pencil_cup(Vector3(0.8, 0.63, -4.0), Color(0.64, 0.34, 0.66))
	_add_laundry_basket(Vector3(4.1, 0.0, -3.45))

func _build_painting_room() -> void:
	# Real proportions: 1.0 x 2.0 m bed, 75 cm desk, 1.8 m bookcase.
	_add_bed(Vector3(3.3, 0.0, -4.85), Color(0.85, 0.55, 0.45))
	_add_model("desk", Vector3(-2.7, 0.0, -5.5), Vector3(1.6, 0.75, 0.7))
	_add_model("chairDesk", Vector3(-2.7, 0.0, -4.7), Vector3(0.5, 0.92, 0.5), PI)
	_add_model("bookcaseOpen", Vector3(-5.4, 0.0, -5.7), Vector3(0.8, 1.8, 0.36))
	_add_model("rugRectangle", Vector3(0.0, 0.0, 0.3), Vector3(3.0, 0.0, 2.0))
	var day_window := Vector3(-3.8, 2.1, -5.82)
	var window_size := Vector2(2.25, 1.3)
	_add_window(day_window, window_size, Color(0.52, 0.65, 0.78))
	_add_rain_light(day_window)
	_add_curtains(day_window, window_size, Color(0.91, 0.66, 0.28), true)
	_add_string_lights(-5.1, -2.5, 3.0, -5.62, Color(1.0, 0.74, 0.4))
	_add_easel(Vector3(0.3, 0.0, -4.4), 0.15)
	_add_newspaper_flat(Vector3(-2.65, 0.752, -5.3), 0.1)
	_add_taped_drawing(Vector3(1.55, 2.0, -5.78), "res://assets/childhood_painting.svg")
	_add_kid_wall_paper(Vector3(-0.6, 2.0, -5.84), Vector2(0.4, 0.34), Color(0.96, 0.92, 0.84), Color(0.86, 0.3, 0.26))
	_add_kid_wall_paper(Vector3(0.45, 2.55, -5.84), Vector2(0.34, 0.42), Color(0.84, 0.9, 0.96), Color(0.28, 0.5, 0.82))
	_add_kid_wall_paper(Vector3(2.8, 2.35, -5.84), Vector2(0.38, 0.32), Color(0.96, 0.9, 0.78), Color(0.3, 0.72, 0.46))
	_add_kid_wall_paper(Vector3(3.5, 1.85, -5.84), Vector2(0.32, 0.38), Color(0.9, 0.84, 0.96), Color(0.72, 0.28, 0.65))
	# Wall shelf above the desk.
	_add_detail_box(Vector3(-1.6, 2.15, -5.7), Vector3(1.6, 0.05, 0.24), Color(0.48, 0.3, 0.16))
	_add_model("books", Vector3(-2.0, 2.175, -5.7), Vector3(0.28, 0.2, 0.18))
	_add_globe(Vector3(-1.2, 2.175, -5.7))
	_add_toy_rocket(Vector3(-5.4, 1.8, -5.7))
	_add_plant(Vector3(-4.35, 1.45, -5.6), 0.6)
	_add_model("books", Vector3(-3.5, 0.75, -5.6), Vector3(0.3, 0.2, 0.2))
	_add_model("lampSquareTable", Vector3(-2.05, 0.75, -5.7), Vector3(0.22, 0.42, 0.22))
	_add_paint_jars(Vector3(-3.15, 0.75, -5.4))
	_add_pencil_cup(Vector3(-2.35, 0.75, -5.55), Color(0.91, 0.78, 0.45))
	_add_wall_poster(Vector3(-0.2, 1.7, -5.84), Color(0.95, 0.84, 0.62), Color(0.35, 0.67, 0.55))

func _build_nursery() -> void:
	_add_asset_centered("bedSingle", Vector3(-2.8, 0.0, -3.8), 1.15, Vector3(0.75, 0.2, -0.95))
	_add_detail_box(Vector3(-2.8, 0.25, -3.8), Vector3(2.25, 0.1, 1.9), Color(0.49, 0.38, 0.65))
	_add_detail_box(Vector3(-2.8, 0.32, -4.42), Vector3(1.0, 0.14, 0.52), Color(0.94, 0.82, 0.79))
	_add_wall_poster(Vector3(-5.25, 2.55, -5.78), Color(0.95, 0.84, 0.68), Color(0.73, 0.43, 0.32))
	_add_wall_poster(Vector3(-1.65, 2.55, -5.78), Color(0.95, 0.84, 0.68), Color(0.58, 0.45, 0.75))
	_add_box(Vector3(1.0, 0.65, -3.8), Vector3(1.2, 1.3, 1.0), Color(0.43, 0.31, 0.22))
	_add_box(Vector3(1.0, 1.35, -3.8), Vector3(1.35, 0.12, 1.1), Color(0.61, 0.43, 0.29))
	_add_asset_centered("bookcaseOpen", Vector3(4.4, 0.0, -5.0), 1.8, Vector3(0.2, 0.44, -0.125))
	_add_asset_centered("lampSquareTable", Vector3(1.0, 1.45, -3.8), 2.0, Vector3(0.12, 0.145, -0.06))
	var night_window := Vector3(-3.8, 2.3, -5.82)
	var window_size := Vector2(2.0, 1.4)
	_add_window(night_window, window_size, Color(0.18, 0.20, 0.34))
	_add_moon_and_stars(night_window)
	_add_curtains(night_window, window_size, Color(0.66, 0.48, 0.69))
	_add_string_lights(-4.5, 4.5, 3.5, -5.62, Color(1.0, 0.72, 0.36))
	_add_wall_stars(Vector3(0.2, 2.6, -5.78), 7, Color(0.98, 0.83, 0.58))
	var ceiling_star_glow := _glow_material(Color(1.0, 0.84, 0.55), 1.35)
	for row in range(4):
		for column in range(7):
			var star_position := Vector3(-4.7 + column * 1.55, 3.96, -4.8 + row * 2.65)
			var star_arm_x := _add_detail_box(star_position, Vector3(0.14, 0.025, 0.035), Color(1.0, 0.84, 0.55))
			var star_arm_z := _add_detail_box(star_position, Vector3(0.035, 0.025, 0.14), Color(1.0, 0.84, 0.55))
			star_arm_x.material_override = ceiling_star_glow
			star_arm_z.material_override = ceiling_star_glow
	var nightlight := OmniLight3D.new()
	nightlight.position = Vector3(1.0, 1.85, -3.8)
	nightlight.light_color = Color(1.0, 0.72, 0.42)
	nightlight.light_energy = 0.82
	nightlight.omni_range = 4.0
	nightlight.shadow_enabled = false
	add_child(nightlight)
	_add_rug(Vector3(0, 0.015, 0.3), Vector2(4.4, 3.5), Color(0.52, 0.38, 0.59))
	_add_sphere(Vector3(0.0, 0.04, 0.3), Vector3(1.75, 0.035, 1.3), Color(0.69, 0.49, 0.67), self, "RugCenter")
	_add_nursery_canopy()
	_add_asset_centered("bear", Vector3(-2.2, 0.72, -3.0), 1.15, Vector3(0.195, 0.225, -0.12))
	_add_plant(Vector3(4.6, 0.55, -4.7), 0.75)
	_add_book_stack(Vector3(0.85, 1.47, -3.8))

func _add_nursery_canopy() -> void:
	var ridge := Vector3(3.85, 1.65, 0.15)
	var left_foot := Vector3(2.55, 0.08, 0.15)
	var right_foot := Vector3(5.15, 0.08, 0.15)
	var fabric_colors := [Color(0.83, 0.65, 0.77), Color(0.72, 0.58, 0.76)]
	for foot_index in range(2):
		var foot: Vector3 = left_foot if foot_index == 0 else right_foot
		var fabric := _add_detail_box(
			(ridge + foot) * 0.5,
			Vector3(ridge.distance_to(foot), 0.045, 2.25),
			fabric_colors[foot_index]
		)
		var slope_angle := atan2(ridge.y - foot.y, absf(ridge.x - foot.x))
		fabric.rotation.z = slope_angle if foot.x < ridge.x else -slope_angle
		_add_rod_between(ridge + Vector3(0.0, 0.0, 1.12), foot + Vector3(0.0, 0.0, 1.12), 0.025, Color(0.52, 0.37, 0.28))
	for side in [-1.0, 1.0]:
		var foot: Vector3 = left_foot if side < 0.0 else right_foot
		for index in range(5):
			var progress := float(index) / 4.0
			var light_position := ridge.lerp(foot, progress) + Vector3(0.0, 0.02, 1.12)
			var bulb := _add_sphere(light_position, Vector3.ONE * 0.075, Color(1.0, 0.76, 0.43), self, "CanopyFairyLight")
			bulb.material_override = _glow_material(Color(1.0, 0.72, 0.36), 2.0)
	_add_lamp_light(Vector3(3.85, 0.38, 0.2), Color(1.0, 0.62, 0.34), 0.42, 2.6)
	_add_nursery_bunny(Vector3(3.95, 0.0, 0.45))

func _add_nursery_bunny(position: Vector3) -> void:
	var cream := Color(0.91, 0.82, 0.72)
	var bunny_body := _add_sphere(position + Vector3(0.0, 0.23, 0.0), Vector3(0.24, 0.3, 0.21), cream, self, "PlushBunny")
	bunny_body.rotation.z = -0.12
	_add_sphere(position + Vector3(0.0, 0.49, -0.015), Vector3(0.2, 0.19, 0.18), cream, self, "PlushBunnyHead")
	for side in [-1.0, 1.0]:
		var ear := _add_sphere(position + Vector3(side * 0.09, 0.72, -0.015), Vector3(0.07, 0.22, 0.065), cream, self, "PlushBunnyEar")
		ear.rotation.z = side * 0.16
		var inner_ear := _add_sphere(position + Vector3(side * 0.09, 0.72, 0.044), Vector3(0.035, 0.15, 0.012), Color(0.86, 0.56, 0.64), self, "PlushBunnyInnerEar")
		inner_ear.rotation.z = side * 0.16
	_add_sphere(position + Vector3(-0.13, 0.07, 0.0), Vector3(0.14, 0.09, 0.15), cream, self, "PlushBunnyFoot")
	_add_sphere(position + Vector3(0.13, 0.07, 0.0), Vector3(0.14, 0.09, 0.15), cream, self, "PlushBunnyFoot")

func _build_car() -> void:
	_add_box(Vector3(-8, -0.16, -15), Vector3(8, 0.12, 30), Color(0.15, 0.16, 0.18))
	_add_box(Vector3(-11.4, -0.08, -15), Vector3(0.8, 0.05, 30), Color(0.29, 0.31, 0.24))
	_add_box(Vector3(-4.6, -0.08, -15), Vector3(0.8, 0.05, 30), Color(0.29, 0.31, 0.24))
	for stripe_z in [-8.0, -12.0, -16.0, -20.0]:
		var stripe := CSGBox3D.new()
		stripe.position = Vector3(-8, -0.08, stripe_z)
		stripe.size = Vector3(0.16, 0.025, 1.8)
		stripe.material = _material(Color(0.83, 0.79, 0.61))
		stripe.use_collision = false
		add_child(stripe)
		var stripe_tween := create_tween().set_loops()
		stripe_tween.tween_property(stripe, "position:z", stripe_z - 12.0, 4.0)
		stripe_tween.tween_callback(func(): stripe.position.z = stripe_z)

	var car_scene := load("res://assets/vehicles/sedan.glb") as PackedScene
	if car_scene == null:
		push_error("Could not load the sedan model for the cassette memory.")
	else:
		var sedan := car_scene.instantiate() as Node3D
		if sedan == null:
			push_error("The sedan model did not produce a Node3D.")
		else:
			sedan.position = Vector3(-8.0, 0.0, -16.0)
			sedan.scale = Vector3.ONE * 1.2
			add_child(sedan)

	_add_box(Vector3(0, 0.35, -2.0), Vector3(6.8, 0.35, 5.0), Color(0.16, 0.17, 0.18))
	_add_box(Vector3(0, 1.0, -2.0), Vector3(6.0, 0.45, 4.2), Color(0.25, 0.19, 0.16))
	_add_box(Vector3(0, 1.28, -2.0), Vector3(5.6, 0.12, 4.0), Color(0.12, 0.12, 0.13))
	_add_box(Vector3(0, 1.65, -3.7), Vector3(5.4, 0.12, 1.0), Color(0.55, 0.39, 0.28))
	_add_box(Vector3(-2.25, 1.5, -2.0), Vector3(0.08, 1.2, 3.8), Color(0.45, 0.65, 0.70, 0.22))
	_add_box(Vector3(2.25, 1.5, -2.0), Vector3(0.08, 1.2, 3.8), Color(0.45, 0.65, 0.70, 0.22))
	_add_box(Vector3(0, 1.75, -2.0), Vector3(0.08, 0.8, 3.8), Color(0.48, 0.44, 0.38))
	_add_box(Vector3(-1.15, 0.82, -2.1), Vector3(1.4, 0.72, 1.1), Color(0.39, 0.23, 0.18))
	_add_box(Vector3(1.1, 0.82, -2.1), Vector3(1.4, 0.72, 1.1), Color(0.39, 0.23, 0.18))
	_add_box(Vector3(0, 1.25, -0.25), Vector3(5.8, 0.12, 0.65), Color(0.13, 0.12, 0.12))
	_add_box(Vector3(0, 1.48, -0.3), Vector3(0.9, 0.35, 0.35), Color(0.20, 0.20, 0.20))
	_add_cylinder(Vector3(-2.1, 1.44, -0.32), 0.30, 0.035, Color(0.11, 0.11, 0.11))
	for x in [-4.6, -2.8, 2.8, 4.6]:
		_add_cylinder(Vector3(x, 0.4, -2.0), 0.68, 0.28, Color(0.08, 0.08, 0.08))
	_add_player()
	_add_sister()

func _build_desk_room() -> void:
	_add_asset_centered("desk", Vector3(2.2, 0.0, -4.2), 2.6, Vector3(0.36, 0.19, -0.19))
	_add_asset_centered("chairDesk", Vector3(2.2, 0.0, -2.9), 2.2, Vector3(0.072, 0.21, -0.06), PI)
	_add_asset_centered("bookcaseOpen", Vector3(4.7, 0.0, -4.8), 2.0, Vector3(0.2, 0.44, -0.125))
	_add_box(Vector3(-3.2, 0.55, -3.8), Vector3(2.8, 1.1, 1.8), Color(0.38, 0.30, 0.24))
	_add_asset_centered("books", Vector3(1.5, 0.92, -4.0), 1.2, Vector3(0.15, 0.12, -0.1))
	_add_box(Vector3(2.4, 1.03, -4.1), Vector3(0.62, 0.04, 0.46), Color(0.91, 0.84, 0.68))
	_add_box(Vector3(2.55, 1.07, -4.1), Vector3(0.52, 0.025, 0.36), Color(0.94, 0.9, 0.79))
	_add_asset_centered("lampSquareTable", Vector3(3.0, 0.95, -4.0), 1.9, Vector3(0.12, 0.145, -0.06))
	_add_box(Vector3(-3.2, 1.15, -3.5), Vector3(2.65, 0.10, 1.65), Color(0.55, 0.42, 0.34))
	var late_window := Vector3(-3.8, 2.3, -5.82)
	var window_size := Vector2(2.3, 1.55)
	_add_window(late_window, window_size, Color(1.0, 0.68, 0.36))
	_add_sun_in_window(late_window)
	_add_curtains(late_window, window_size, Color(0.7, 0.36, 0.24), true)
	_add_string_lights(-4.8, 4.6, 3.55, -5.62, Color(1.0, 0.7, 0.34))
	_add_asset_centered("rugRectangle", Vector3(2.0, 0.015, -2.1), 2.0, Vector3(0.785, 0.005, -0.46))
	_add_pencil_cup(Vector3(1.7, 0.75, -4.05), Color(0.55, 0.36, 0.24))
	_add_plant(Vector3(-4.65, 1.42, -5.52), 0.7)
	_add_wall_frame(Vector3(0.5, 2.45, -5.78), Color(0.42, 0.26, 0.15))
	_add_book_stack(Vector3(3.75, 0.75, -4.05))

func _add_window(position: Vector3, size: Vector2 = Vector2(2.0, 1.4), pane_color: Color = Color(0.45, 0.72, 0.82)) -> void:
	var pane := _add_detail_box(position, Vector3(size.x, size.y, 0.05), pane_color)
	pane.material_override = _glow_material(pane_color, 0.6)
	var frame_color := Color(0.91, 0.84, 0.68)
	var frame_position := position + Vector3(0.0, 0.0, 0.045)
	_add_detail_box(frame_position, Vector3(0.07, size.y, 0.08), frame_color)
	_add_detail_box(frame_position + Vector3(-size.x * 0.5, 0.0, 0.0), Vector3(0.08, size.y + 0.12, 0.08), frame_color)
	_add_detail_box(frame_position + Vector3(size.x * 0.5, 0.0, 0.0), Vector3(0.08, size.y + 0.12, 0.08), frame_color)
	_add_detail_box(frame_position, Vector3(size.x + 0.08, 0.07, 0.08), frame_color)
	_add_detail_box(frame_position + Vector3(0.0, -size.y * 0.5, 0.0), Vector3(size.x + 0.12, 0.08, 0.08), frame_color)
	_add_detail_box(frame_position + Vector3(0.0, size.y * 0.5, 0.0), Vector3(size.x + 0.12, 0.08, 0.08), frame_color)

func _add_curtains(position: Vector3, window_size: Vector2, cloth_color: Color, gingham: bool = false) -> void:
	var panel_width := 0.42
	var curtain_depth := 0.14
	var panel_color := cloth_color
	for side in [-1.0, 1.0]:
		var panel_center := Vector3(position.x + side * (window_size.x * 0.5 + panel_width * 0.42), position.y, position.z + 0.12)
		_add_detail_box(panel_center, Vector3(panel_width, window_size.y + 0.22, curtain_depth), panel_color)
		if gingham:
			_add_detail_box(panel_center + Vector3(0.0, 0.0, curtain_depth * 0.5 + 0.012), Vector3(panel_width * 0.24, window_size.y + 0.2, 0.025), Color(0.98, 0.85, 0.66))
			for row in range(4):
				var stripe_y := position.y - window_size.y * 0.34 + row * window_size.y * 0.22
				_add_detail_box(Vector3(panel_center.x, stripe_y, position.z + curtain_depth * 0.5 + 0.022), Vector3(panel_width, 0.055, 0.025), Color(0.98, 0.85, 0.66))
	_add_detail_box(Vector3(position.x, position.y + window_size.y * 0.5 + 0.17, position.z + 0.12), Vector3(window_size.x + 0.92, 0.3, curtain_depth), cloth_color.darkened(0.08))
	_add_rod_between(
		Vector3(position.x - window_size.x * 0.5 - 0.5, position.y + window_size.y * 0.5 + 0.34, position.z + 0.14),
		Vector3(position.x + window_size.x * 0.5 + 0.5, position.y + window_size.y * 0.5 + 0.34, position.z + 0.14),
		0.025,
		Color(0.32, 0.22, 0.15)
	)

func _add_moon_and_stars(window_position: Vector3) -> void:
	var moon_position := window_position + Vector3(-0.45, 0.27, 0.09)
	_add_wall_disc(moon_position, 0.2, Color(0.96, 0.85, 0.62))
	_add_wall_disc(moon_position + Vector3(0.1, 0.08, 0.018), 0.18, Color(0.12, 0.12, 0.27))
	for star_offset in [Vector2(0.42, 0.42), Vector2(0.68, -0.18), Vector2(-0.78, -0.28), Vector2(0.05, -0.45)]:
		var star_position := window_position + Vector3(star_offset.x, star_offset.y, 0.08)
		_add_detail_box(star_position, Vector3(0.07, 0.07, 0.025), Color(1.0, 0.84, 0.52))
	var moonlight := OmniLight3D.new()
	moonlight.position = window_position + Vector3(0.0, 0.0, 1.0)
	moonlight.light_color = Color(0.42, 0.5, 0.85)
	moonlight.light_energy = 0.22
	moonlight.omni_range = 4.5
	moonlight.shadow_enabled = false
	add_child(moonlight)

func _add_sun_in_window(window_position: Vector3) -> void:
	_add_wall_disc(window_position + Vector3(-0.55, 0.27, 0.09), 0.18, Color(1.0, 0.82, 0.43))
	var sunlight := OmniLight3D.new()
	sunlight.position = window_position + Vector3(0.0, 0.0, 1.0)
	sunlight.light_color = Color(1.0, 0.77, 0.48)
	sunlight.light_energy = 0.8
	sunlight.omni_range = 6.0
	sunlight.shadow_enabled = false
	add_child(sunlight)

func _add_string_lights(start_x: float, end_x: float, height: float, z_position: float, bulb_color: Color) -> void:
	var previous_point := Vector3.ZERO
	for index in range(11):
		var progress := float(index) / 10.0
		var point := Vector3(lerpf(start_x, end_x, progress), height - sin(progress * PI) * 0.24, z_position)
		if index > 0:
			_add_rod_between(previous_point, point, 0.012, Color(0.18, 0.12, 0.1))
		var bulb := _add_sphere(point, Vector3.ONE * 0.11, bulb_color, self, "FairyLight")
		bulb.material_override = _glow_material(bulb_color, 2.0)
		# One light for the whole string keeps each scene within 3-4 lights.
		if index == 5:
			var bulb_light := OmniLight3D.new()
			bulb_light.name = "StringLightGlow"
			bulb_light.position = point
			bulb_light.light_color = bulb_color
			bulb_light.light_energy = 0.55
			bulb_light.omni_range = 5.0
			bulb_light.shadow_enabled = false
			add_child(bulb_light)
		previous_point = point

func _add_wood_floor() -> void:
	for index in range(12):
		var plank_color := Color(0.31, 0.2, 0.13)
		if index % 3 == 1:
			plank_color = Color(0.35, 0.23, 0.15)
		elif index % 3 == 2:
			plank_color = Color(0.28, 0.18, 0.12)
		_add_detail_box(Vector3(-5.5 + index, 0.004, 0.0), Vector3(0.98, 0.01, 11.9), plank_color)

func _add_detail_box(position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var detail := MeshInstance3D.new()
	detail.mesh = _box_mesh(size)
	detail.position = position
	detail.material_override = _material(color)
	add_child(detail)
	return detail

func _add_rod_between(start: Vector3, finish: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var direction := finish - start
	var rod := MeshInstance3D.new()
	rod.mesh = _cylinder_mesh(radius, direction.length())
	rod.position = (start + finish) * 0.5
	rod.quaternion = Quaternion(Vector3.UP, direction.normalized())
	rod.material_override = _material(color)
	add_child(rod)
	return rod

func _add_wall_disc(position: Vector3, radius: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.035
	mesh.radial_segments = 24
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.position = position
	disc.rotation.x = PI / 2.0
	disc.material_override = _material(color)
	add_child(disc)

func _add_plant(position: Vector3, plant_scale: float) -> void:
	_add_cylinder(position + Vector3(0.0, 0.12 * plant_scale, 0.0), 0.16 * plant_scale, 0.24 * plant_scale, Color(0.72, 0.39, 0.23))
	_add_rod_between(
		position + Vector3(0.0, 0.22 * plant_scale, 0.0),
		position + Vector3(0.0, 0.66 * plant_scale, 0.0),
		0.025 * plant_scale,
		Color(0.25, 0.42, 0.22)
	)
	for index in range(5):
		var angle := float(index) * TAU / 5.0
		var leaf_position := position + Vector3(cos(angle) * 0.16, 0.42 + sin(float(index) * 1.4) * 0.12, sin(angle) * 0.08) * plant_scale
		var leaf := _add_sphere(leaf_position, Vector3(0.16, 0.25, 0.09) * plant_scale, Color(0.27, 0.48, 0.28), self, "PlantLeaf")
		leaf.rotation.z = angle * 0.45

func _add_flower_vase(position: Vector3) -> void:
	_add_cylinder(position + Vector3(0.0, 0.1, 0.0), 0.07, 0.2, Color(0.92, 0.83, 0.68))
	for index in range(3):
		var flower_position := position + Vector3((index - 1) * 0.07, 0.34 + (index % 2) * 0.06, 0.0)
		_add_rod_between(position + Vector3((index - 1) * 0.03, 0.18, 0.0), flower_position, 0.008, Color(0.31, 0.48, 0.25))
		_add_sphere(flower_position, Vector3.ONE * 0.075, Color(0.92, 0.72, 0.38), self, "KitchenFlower")

func _add_fruit_bowl(position: Vector3) -> void:
	_add_cylinder(position + Vector3(0.0, 0.03, 0.0), 0.15, 0.06, Color(0.79, 0.48, 0.26))
	for fruit in [
		Vector3(-0.06, 0.085, 0.0),
		Vector3(0.03, 0.095, 0.04),
		Vector3(0.08, 0.075, -0.03),
	]:
		_add_sphere(position + fruit, Vector3(0.08, 0.07, 0.075), Color(0.82, 0.31, 0.18), self, "Fruit")

func _add_kettle(position: Vector3) -> void:
	_add_cylinder(position + Vector3(0.0, 0.09, 0.0), 0.095, 0.18, Color(0.88, 0.38, 0.18))
	_add_sphere(position + Vector3(0.0, 0.2, 0.0), Vector3(0.09, 0.05, 0.09), Color(0.92, 0.65, 0.32), self, "KettleLid")
	_add_rod_between(position + Vector3(0.08, 0.1, 0.0), position + Vector3(0.18, 0.16, 0.0), 0.016, Color(0.82, 0.36, 0.19))
	_add_rod_between(position + Vector3(-0.09, 0.05, 0.0), position + Vector3(-0.1, 0.2, 0.0), 0.012, Color(0.24, 0.18, 0.14))

func _add_umbrella_stand(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "UmbrellaStand")
	_part_cylinder(root, Vector3(0.0, 0.08, 0.0), 0.085, 0.16, Color(0.42, 0.34, 0.26))
	_part_cylinder(root, Vector3(0.0, 0.42, 0.0), 0.055, 0.68, Color(0.38, 0.30, 0.22))
	var umbrella_a := _part_cylinder(root, Vector3(-0.022, 0.42, 0.0), 0.012, 0.6, Color(0.24, 0.28, 0.44))
	umbrella_a.rotation.z = 0.14
	var umbrella_b := _part_cylinder(root, Vector3(0.018, 0.4, 0.015), 0.012, 0.58, Color(0.56, 0.24, 0.26))
	umbrella_b.rotation.z = -0.11
	_part_sphere(root, Vector3(-0.052, 0.74, 0.0), Vector3(0.03, 0.03, 0.03), Color(0.3, 0.22, 0.14))
	_part_sphere(root, Vector3(0.038, 0.72, 0.015), Vector3(0.03, 0.03, 0.03), Color(0.3, 0.22, 0.14))

func _add_wall_clock(position: Vector3) -> void:
	_add_wall_disc(position, 0.16, Color(0.90, 0.86, 0.78))
	_add_wall_disc(position + Vector3(0.0, 0.0, 0.028), 0.13, Color(0.96, 0.93, 0.86))
	_add_wall_disc(position + Vector3(0.0, 0.0, 0.052), 0.018, Color(0.24, 0.18, 0.14))
	var hour := _add_detail_box(position + Vector3(0.0, 0.0, 0.072), Vector3(0.01, 0.07, 0.01), Color(0.24, 0.18, 0.14))
	hour.rotation.z = 1.05
	var minute := _add_detail_box(position + Vector3(0.0, 0.0, 0.072), Vector3(0.008, 0.096, 0.008), Color(0.24, 0.18, 0.14))
	minute.rotation.z = -0.12

func _add_clip_dish(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "ClipDish")
	_part_cylinder(root, Vector3(0.0, 0.015, 0.0), 0.08, 0.03, Color(0.84, 0.74, 0.62))
	for i in range(3):
		var angle := float(i) * TAU / 3.0
		var offset := Vector3(cos(angle) * 0.028, 0.034, sin(angle) * 0.022)
		var clip := _part_box(root, offset, Vector3(0.044, 0.006, 0.012), Color(0.76, 0.80, 0.86))
		clip.rotation.y = angle

func _add_wall_frame(position: Vector3, frame_color: Color) -> void:
	_add_detail_box(position, Vector3(0.72, 0.62, 0.1), frame_color)
	_add_detail_box(position + Vector3(0.0, 0.0, 0.065), Vector3(0.56, 0.46, 0.025), Color(0.91, 0.81, 0.65))
	_add_detail_box(position + Vector3(0.0, -0.08, 0.085), Vector3(0.28, 0.2, 0.02), Color(0.63, 0.38, 0.27))
	_add_sphere(position + Vector3(-0.12, 0.14, 0.1), Vector3(0.1, 0.12, 0.035), Color(0.86, 0.59, 0.42), self, "PhotoDetail")
	_add_sphere(position + Vector3(0.12, 0.14, 0.1), Vector3(0.1, 0.12, 0.035), Color(0.68, 0.76, 0.57), self, "PhotoDetail")

func _add_wall_poster(position: Vector3, paper_color: Color, art_color: Color) -> void:
	_add_detail_box(position, Vector3(0.72, 0.88, 0.06), Color(0.88, 0.81, 0.68))
	_add_detail_box(position + Vector3(0.0, 0.0, 0.04), Vector3(0.62, 0.78, 0.025), paper_color)
	_add_wall_disc(position + Vector3(0.0, 0.12, 0.075), 0.14, art_color)
	_add_detail_box(position + Vector3(0.0, -0.23, 0.08), Vector3(0.38, 0.06, 0.025), art_color.darkened(0.12))

func _add_wall_record(position: Vector3) -> void:
	_add_wall_disc(position, 0.37, Color(0.08, 0.065, 0.085))
	_add_wall_disc(position + Vector3(0.0, 0.0, 0.025), 0.1, Color(0.79, 0.39, 0.33))
	_add_wall_disc(position + Vector3(0.0, 0.0, 0.05), 0.025, Color(0.18, 0.13, 0.12))

func _build_open_wardrobe(position: Vector3) -> void:
	_add_detail_box(position + Vector3(0.0, 1.35, -0.46), Vector3(1.75, 2.7, 0.12), Color(0.28, 0.2, 0.22))
	_add_detail_box(position + Vector3(-0.86, 1.35, 0.0), Vector3(0.12, 2.7, 0.94), Color(0.58, 0.39, 0.28))
	_add_detail_box(position + Vector3(0.86, 1.35, 0.0), Vector3(0.12, 2.7, 0.94), Color(0.58, 0.39, 0.28))
	_add_detail_box(position + Vector3(0.0, 2.64, 0.0), Vector3(1.84, 0.12, 0.94), Color(0.58, 0.39, 0.28))
	_add_detail_box(position + Vector3(0.0, 0.12, 0.0), Vector3(1.84, 0.18, 0.94), Color(0.47, 0.31, 0.23))
	_add_detail_box(position + Vector3(0.0, 2.05, 0.0), Vector3(1.6, 0.08, 0.72), Color(0.72, 0.53, 0.37))
	_add_rod_between(position + Vector3(-0.6, 1.95, 0.22), position + Vector3(0.6, 1.95, 0.22), 0.025, Color(0.77, 0.62, 0.43))
	var clothing_colors: Array[Color] = [
		Color(0.61, 0.33, 0.43),
		Color(0.4, 0.47, 0.59),
		Color(0.78, 0.59, 0.35),
		Color(0.5, 0.32, 0.56),
	]
	for index in range(clothing_colors.size()):
		var x := position.x - 0.48 + index * 0.31
		_add_rod_between(Vector3(x, 1.88, position.z + 0.21), Vector3(x + 0.17, 1.88, position.z + 0.21), 0.012, Color(0.87, 0.77, 0.6))
		_add_detail_box(Vector3(x + 0.08, 1.42, position.z + 0.22), Vector3(0.25, 0.9, 0.08), clothing_colors[index])

func _add_laundry_basket(position: Vector3) -> void:
	var basket_color := Color(0.64, 0.49, 0.35)
	_add_detail_box(position + Vector3(0.0, 0.27, 0.0), Vector3(0.74, 0.54, 0.62), basket_color.darkened(0.12))
	for side in [-1.0, 1.0]:
		for slat in range(5):
			var z := position.z - 0.25 + slat * 0.12
			_add_detail_box(Vector3(position.x + side * 0.33, position.y + 0.27, z), Vector3(0.035, 0.5, 0.035), basket_color.lightened(0.1))
	for clothing_offset in [Vector3(-0.15, 0.55, -0.08), Vector3(0.1, 0.58, 0.06)]:
		_add_sphere(position + clothing_offset, Vector3(0.22, 0.1, 0.17), Color(0.54, 0.34, 0.53), self, "Laundry")

func _add_pencil_cup(position: Vector3, cup_color: Color) -> void:
	_add_cylinder(position + Vector3(0.0, 0.05, 0.0), 0.045, 0.1, cup_color)
	var pencil_colors: Array[Color] = [Color(0.82, 0.28, 0.2), Color(0.24, 0.48, 0.74), Color(0.86, 0.68, 0.22), Color(0.3, 0.58, 0.38)]
	for index in range(pencil_colors.size()):
		var offset := Vector3((index - 1.5) * 0.016, 0.17 + (index % 2) * 0.02, 0.0)
		_add_rod_between(position + offset + Vector3(0.0, -0.1, 0.0), position + offset, 0.006, pencil_colors[index])

func _add_paint_jars(position: Vector3) -> void:
	var jar_colors: Array[Color] = [Color(0.94, 0.64, 0.18), Color(0.25, 0.48, 0.77), Color(0.8, 0.25, 0.23), Color(0.26, 0.62, 0.4)]
	for index in range(jar_colors.size()):
		var jar_position := position + Vector3(index * 0.1, 0.0, 0.0)
		_add_cylinder(jar_position + Vector3(0.0, 0.035, 0.0), 0.038, 0.07, jar_colors[index])
		_add_cylinder(jar_position + Vector3(0.0, 0.076, 0.0), 0.04, 0.016, Color(0.9, 0.82, 0.67))

func _add_globe(position: Vector3) -> void:
	_add_cylinder(position + Vector3(0.0, 0.04, 0.0), 0.12, 0.08, Color(0.42, 0.29, 0.18))
	_add_rod_between(position + Vector3(0.0, 0.06, 0.0), position + Vector3(0.0, 0.23, 0.0), 0.025, Color(0.42, 0.29, 0.18))
	_add_sphere(position + Vector3(0.0, 0.42, 0.0), Vector3(0.34, 0.34, 0.34), Color(0.28, 0.62, 0.73), self, "Globe")
	_add_wall_disc(position + Vector3(0.0, 0.42, 0.18), 0.09, Color(0.39, 0.59, 0.34))

func _add_toy_rocket(position: Vector3) -> void:
	var body := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.09
	body_mesh.bottom_radius = 0.13
	body_mesh.height = 0.42
	body.mesh = body_mesh
	body.position = position + Vector3(0.0, 0.24, 0.0)
	body.material_override = _material(Color(0.91, 0.84, 0.66))
	add_child(body)
	var nose := MeshInstance3D.new()
	var nose_mesh := CylinderMesh.new()
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.1
	nose_mesh.height = 0.18
	nose.mesh = nose_mesh
	nose.position = position + Vector3(0.0, 0.54, 0.0)
	nose.material_override = _material(Color(0.82, 0.3, 0.22))
	add_child(nose)
	_add_detail_box(position + Vector3(-0.14, 0.1, 0.0), Vector3(0.12, 0.18, 0.06), Color(0.82, 0.3, 0.22))
	_add_detail_box(position + Vector3(0.14, 0.1, 0.0), Vector3(0.12, 0.18, 0.06), Color(0.82, 0.3, 0.22))

func _add_taped_drawing(position: Vector3, texture_path: String) -> void:
	var paper := MeshInstance3D.new()
	var paper_mesh := PlaneMesh.new()
	paper_mesh.size = Vector2(1.65, 1.45)
	paper.mesh = paper_mesh
	paper.position = position
	paper.rotation.x = PI / 2.0
	var paper_material := StandardMaterial3D.new()
	paper_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper_material.albedo_texture = load(texture_path) as Texture2D
	paper_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material_override = paper_material
	add_child(paper)
	for tape_offset in [Vector2(-0.7, 0.62), Vector2(0.7, 0.62), Vector2(-0.7, -0.62), Vector2(0.7, -0.62)]:
		_add_detail_box(position + Vector3(tape_offset.x, tape_offset.y, 0.03), Vector3(0.22, 0.1, 0.035), Color(0.94, 0.79, 0.56, 0.86))

func _add_wall_stars(center: Vector3, count: int, color: Color) -> void:
	for index in range(count):
		var x := center.x - 2.1 + index * 0.9
		var y := center.y + sin(float(index) * 1.7) * 0.5
		var star_position := Vector3(x, y, center.z + 0.04)
		_add_detail_box(star_position, Vector3(0.14, 0.035, 0.025), color)
		_add_detail_box(star_position, Vector3(0.035, 0.14, 0.025), color)

## A roomy bed (default 1.4 x 2.1 m) built from the one bed model: its own
## mattress, cover and pillow, with the cover recoloured. Nothing is stacked on
## top, so it never reads as two beds. Head against the back wall (-Z).
## Returns the height of the top of the cover.
func _add_bed(position: Vector3, blanket_color: Color, size: Vector2 = Vector2(1.4, 2.1)) -> float:
	# bedSingle.glb: headboard top is the model's full height; the cover top
	# sits at 69 % of it. 0.8 m overall puts the cover at a real 55 cm.
	var height := 0.8
	var bed := _add_model("bedSingle", position, Vector3(size.x, height, size.y))
	if bed != null:
		var cover_material := _material(blanket_color)
		cover_material.roughness = 1.0
		for node in bed.find_children("cover", "MeshInstance3D", true, false):
			(node as MeshInstance3D).set_surface_override_material(0, cover_material)
	return position.y + height * 0.69

func _add_book_stack(position: Vector3) -> void:
	_add_box(position, Vector3(0.42, 0.08, 0.3), Color(0.46, 0.25, 0.21))
	_add_box(position + Vector3(0.03, 0.09, 0.02), Vector3(0.40, 0.08, 0.3), Color(0.30, 0.43, 0.53))
	_add_box(position + Vector3(-0.02, 0.18, -0.02), Vector3(0.42, 0.08, 0.3), Color(0.66, 0.49, 0.27))

func _add_lamp(position: Vector3, glow: Color) -> void:
	_add_cylinder(position + Vector3(0, 0.16, 0), 0.045, 0.32, Color(0.22, 0.20, 0.18))
	_add_sphere(position + Vector3(0, 0.38, 0), Vector3(0.22, 0.18, 0.22), glow, self, "LampShade")
	var light := OmniLight3D.new()
	light.position = position + Vector3(0, 0.38, 0)
	light.light_color = glow
	light.light_energy = 0.45
	light.omni_range = 3.0
	add_child(light)

func _add_rug(position: Vector3, size: Vector2, color: Color) -> void:
	_add_box(position, Vector3(size.x, 0.035, size.y), color)
	_add_box(position + Vector3(0, 0.022, -size.y * 0.43), Vector3(size.x * 0.88, 0.012, 0.06), Color(0.83, 0.73, 0.59))
	_add_box(position + Vector3(0, 0.022, size.y * 0.43), Vector3(size.x * 0.88, 0.012, 0.06), Color(0.83, 0.73, 0.59))

func _add_picture(position: Vector3, texture_path: String) -> void:
	_add_box(position + Vector3(0, 0, -0.04), Vector3(1.38, 1.15, 0.12), Color(0.38, 0.24, 0.14))
	var picture := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.18, 0.95)
	picture.mesh = plane
	picture.position = position + Vector3(0, 0, 0.035)
	picture.rotation.x = PI / 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = load(texture_path) as Texture2D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	picture.material_override = material
	add_child(picture)

func _add_cylinder(position: Vector3, radius: float, height: float, color: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = _cylinder_mesh(radius, height)
	instance.position = position
	instance.material_override = _material(color)
	add_child(instance)

func _add_box(position: Vector3, size: Vector3, color: Color, parent: Node3D = null) -> void:
	var box := CSGBox3D.new()
	box.position = position
	box.size = size
	box.material = _material(color)
	if color.a < 1.0:
		box.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.use_collision = parent == null
	if parent == null:
		add_child(box)
	else:
		parent.add_child(box)

func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_cache[key] = material
	return material

# ---------------------------------------------------------------------------
# Memory layer: clutter, gentle motion, dust, ambience and a soft glow on the
# memory object. Added on top of each room built above; nothing here changes
# the dialogue flow, the timer or how the player moves.
# ---------------------------------------------------------------------------

func _add_memory_details() -> void:
	match scene_id:
		"hairclip":
			_detail_kitchen()
		"sweater":
			_detail_sweater_room()
		"painting":
			_detail_painting_room()
		"teddy_bear":
			_detail_nursery()
		"letter":
			_detail_desk_room()
	_soften_key_light_shadows()

# Surface heights below are measured from the furniture models as placed by
# _add_asset_centered (kitchen table top 0.32, desks 0.43 / 0.50).

func _detail_kitchen() -> void:
	var table_top := 0.75
	# The memory object: her hairclip on the table, softly glowing.
	_add_hairclip_prop(Vector3(0.15, table_top + 0.004, -1.6), 0.5)
	_add_focus_glow(Vector3(0.15, table_top + 0.06, -1.6), 0.26)
	# Hair half done: hairspray, shampoo, a comb and a hand mirror.
	_add_bottle(Vector3(-0.15, table_top, -1.75), Color(0.86, 0.45, 0.52), Color(0.92, 0.9, 0.86), 0.22, 0.035)
	_add_bottle(Vector3(-0.02, table_top, -2.02), Color(0.42, 0.66, 0.7), Color(0.95, 0.92, 0.85), 0.17, 0.04)
	var comb := _add_detail_box(Vector3(0.48, table_top + 0.005, -1.52), Vector3(0.17, 0.008, 0.035), Color(0.3, 0.22, 0.2))
	comb.rotation.y = -0.4
	_add_hand_mirror(Vector3(0.72, table_top, -1.72), 0.9)
	# Breakfast for two.
	_add_mug(Vector3(1.25, table_top, -1.65), Color(0.93, 0.86, 0.74), 0.4)
	_add_mug(Vector3(-0.2, table_top, -2.3), Color(0.78, 0.38, 0.27), 2.2)
	_add_plate_with_toast(Vector3(1.0, table_top, -2.25), 0.3)
	# Foreground, behind the player: the door, a mat, shoes, a coat on a hook.
	_add_door_on_front_wall(-3.4, Color(0.55, 0.36, 0.22))
	_add_detail_box(Vector3(-3.4, 0.012, 5.35), Vector3(1.0, 0.02, 0.6), Color(0.6, 0.42, 0.26))
	_add_shoe_pair(Vector3(-2.75, 0.0, 5.45), Color(0.72, 0.5, 0.36), 0.35)
	_add_shoe_pair(Vector3(-3.8, 0.0, 5.3), Color(0.32, 0.36, 0.5), -0.25, 0.85)
	_add_coat_on_hook(Vector3(-2.2, 1.75, 5.88), Color(0.68, 0.44, 0.3))
	_add_umbrella_stand(Vector3(-2.8, 0.0, 5.1))
	_add_wall_clock(Vector3(4.8, 2.6, -5.78))
	_add_clip_dish(Vector3(-4.3, 0.92, -5.4))
	_add_plant(Vector3(5.2, 0.0, 4.9), 1.7)
	# Middle ground: a stool with the newspaper, a calendar on the wall.
	var stool_top := _add_small_table(Vector3(4.3, 0.0, 0.6), Vector2(0.45, 0.45), 0.62, Color(0.6, 0.4, 0.25))
	_add_papers(Vector3(4.3, stool_top, 0.6), Color(0.9, 0.87, 0.8), [Vector3(0.0, 0.0, 0.2), Vector3(0.04, 0.03, -0.15)])
	_add_wall_calendar(Vector3(-5.88, 2.05, -1.2))
	# Life: a sheer curtain in the morning breeze, dust in the sun.
	_add_swaying_sheer(Vector3(2.1, 2.1, -5.82), Vector2(2.4, 1.3))
	_pulse_light(get_node_or_null("StringLightGlow") as Light3D, 0.45, 0.6, 2.4)
	_add_dust_motes(Vector3(1.5, 1.9, -3.0), Vector3(2.6, 1.3, 2.4), 40, Color(1.0, 0.86, 0.6))
	_add_ambient_sound(Vector3(2.1, 2.0, -5.0), 0.1, 2.2)

func _detail_sweater_room() -> void:
	var desk_top := 0.43
	var bed_top := 0.55
	# The desk lamp is the warm key light of this late-night room.
	_add_lamp_light(Vector3(0.45, 1.02, -3.85), Color(1.0, 0.66, 0.36), 0.65, 3.6)
	_add_mug(Vector3(1.0, desk_top, -3.4), Color(0.55, 0.38, 0.6), -0.6)
	_add_papers(Vector3(0.25, desk_top, -3.45), Color(0.94, 0.91, 0.84), [Vector3(0.0, 0.0, 0.25), Vector3(0.06, -0.04, -0.1), Vector3(-0.05, 0.02, 0.6)])
	_add_candle(Vector3(-0.22, desk_top, -3.5))
	# Laundry soap: the jug beside the laundry basket, clothes folded on the bed.
	_add_bottle(Vector3(4.62, 0.0, -2.88), Color(0.36, 0.6, 0.85), Color(0.95, 0.95, 0.95), 0.3, 0.09)
	_add_folded_blanket(Vector3(-2.4, bed_top, -2.8), Vector3(0.36, 0.045, 0.3), Color(0.82, 0.74, 0.62), 0.2)
	_add_folded_blanket(Vector3(-2.38, bed_top + 0.14, -2.82), Vector3(0.34, 0.04, 0.28), Color(0.46, 0.55, 0.66), -0.1)
	# Floor clutter, kept off her chase path's colliders (no collision).
	_add_shoe_pair(Vector3(-1.5, 0.0, -2.0), Color(0.9, 0.88, 0.84), 0.6)
	var sock_a := _add_detail_box(Vector3(-0.9, 0.012, -0.9), Vector3(0.09, 0.02, 0.2), Color(0.84, 0.5, 0.56))
	sock_a.rotation.y = 0.7
	var sock_b := _add_detail_box(Vector3(0.6, 0.012, 0.4), Vector3(0.09, 0.02, 0.2), Color(0.84, 0.5, 0.56))
	sock_b.rotation.y = -0.4
	_add_dropped_jeans(Vector3(1.7, 0.0, -0.9), -0.7)
	_add_open_book(Vector3(-1.6, 0.03, 1.0), 0.3, Color(0.42, 0.3, 0.5))
	# Foreground.
	_add_door_on_front_wall(3.2, Color(0.4, 0.3, 0.36))
	_add_shoe_pair(Vector3(2.5, 0.0, 5.4), Color(0.25, 0.22, 0.28), -0.2)
	_add_floor_cushion(Vector3(-3.6, 0.0, 2.4), Color(0.55, 0.4, 0.6))
	# Life: night breeze, twinkling string lights, a candle flame.
	_add_swaying_sheer(Vector3(-3.8, 2.3, -5.82), Vector2(2.2, 1.5))
	_pulse_light(get_node_or_null("StringLightGlow") as Light3D, 0.4, 0.62, 1.8)
	_add_dust_motes(Vector3(-1.0, 1.8, -2.5), Vector3(3.5, 1.4, 3.0), 24, Color(0.86, 0.84, 1.0))
	_add_ambient_sound(Vector3(-3.8, 2.0, -5.0), 0.03, 3.5)

func _detail_painting_room() -> void:
	var desk_top := 0.75
	# The memory object: her favourite painting, glowing softly on the wall.
	_add_focus_glow(Vector3(1.55, 2.0, -5.8), 1.25, 0.7, false)
	# Paint and pencil shavings on the desk.
	_add_pencil_shavings(Vector3(-2.2, desk_top, -5.25))
	_add_detail_box(Vector3(-2.4, desk_top + 0.015, -5.3), Vector3(0.04, 0.03, 0.03), Color(0.85, 0.3, 0.25))
	_add_open_book(Vector3(-3.05, desk_top + 0.004, -5.25), -0.2, Color(0.25, 0.42, 0.5))
	_add_brush_cup(Vector3(-3.3, desk_top, -5.62))
	# Drawings and crayons on the rug.
	_add_drawing_on_floor(Vector3(-0.7, 0.03, 0.6), 0.4, Color(0.9, 0.55, 0.3))
	_add_drawing_on_floor(Vector3(0.4, 0.03, 1.3), -0.5, Color(0.35, 0.6, 0.8))
	_add_crayons(Vector3(0.75, 0.03, 0.95))
	# Her backpack and shoes by the bed.
	_add_backpack(Vector3(4.5, 0.0, -2.9), -0.5, Color(0.72, 0.42, 0.3))
	_add_shoe_pair(Vector3(2.4, 0.0, -3.4), Color(0.85, 0.7, 0.45), 0.9)
	# Foreground.
	_add_door_on_front_wall(-3.2, Color(0.62, 0.48, 0.32))
	_add_floor_cushion(Vector3(-2.4, 0.0, 2.6), Color(0.9, 0.72, 0.42))
	_add_plant(Vector3(5.1, 0.0, 4.8), 1.5)
	# Life: curtain in the afternoon breeze, dust drifting in the sunbeam.
	_add_swaying_sheer(Vector3(-3.8, 2.1, -5.82), Vector2(2.25, 1.3))
	_add_rain_on_window(Vector3(-3.8, 2.1, -5.82), Vector2(2.25, 1.3))
	_add_dust_motes(Vector3(-2.0, 1.6, -4.4), Vector3(1.8, 1.0, 1.6), 32, Color(1.0, 0.86, 0.68))
	_pulse_light(get_node_or_null("StringLightGlow") as Light3D, 0.38, 0.55, 2.2)
	_add_ambient_sound(Vector3(-3.8, 2.0, -5.0), 0.42, 1.6)

func _detail_nursery() -> void:
	var dresser_top := 1.41
	# The memory object: the bear on the bed, glowing softly.
	_add_focus_glow(Vector3(-2.2, 0.95, -2.95), 0.42)
	# Baby powder on the dresser beside the nightlight.
	_add_bottle(Vector3(1.42, dresser_top, -3.55), Color(0.97, 0.96, 0.94), Color(0.62, 0.76, 0.9), 0.16, 0.035)
	# The nightlight breathes slowly.
	_pulse_light(_find_omni_near(Vector3(1.0, 1.85, -3.8)), 0.6, 0.78, 2.8)
	_add_star_mobile(Vector3(-2.8, 3.15, -3.7))
	_add_folded_blanket(Vector3(-2.8, 0.3, -3.0), Vector3(1.5, 0.05, 0.32), Color(0.95, 0.86, 0.72), 0.0)
	# Toys and slippers on the floor.
	_add_toy_blocks(Vector3(-0.9, 0.0, -1.2))
	_add_shoe_pair(Vector3(-1.45, 0.0, -2.4), Color(0.92, 0.62, 0.72), 1.2, 0.6)
	_add_open_book(Vector3(0.5, 0.03, 0.9), 0.5, Color(0.86, 0.6, 0.35))
	# Foreground: the door with warm hallway light under it.
	_add_door_on_front_wall(3.4, Color(0.48, 0.38, 0.52))
	var hall_light := _add_detail_box(Vector3(3.4, 0.012, 5.84), Vector3(0.9, 0.02, 0.06), Color(1.0, 0.75, 0.4))
	hall_light.material_override = _glow_material(Color(1.0, 0.75, 0.4), 2.5)
	_add_floor_cushion(Vector3(-3.4, 0.0, 2.2), Color(0.66, 0.55, 0.78))
	# Life: twinkling string lights, a little dust in the lamplight.
	_pulse_light(get_node_or_null("StringLightGlow") as Light3D, 0.4, 0.58, 2.1)
	_add_dust_motes(Vector3(0.5, 1.8, -3.0), Vector3(2.5, 1.2, 2.0), 20, Color(1.0, 0.8, 0.6))
	_add_ambient_sound(Vector3(1.0, 1.5, -3.8), 0.025, 3.5)

func _detail_desk_room() -> void:
	var desk_top := 0.5
	var bed_top := 1.2
	# The memory object: the letter on her desk, glowing softly.
	_add_focus_glow(Vector3(2.45, 1.1, -4.1), 0.38)
	# The desk lamp that "fades out" at the end of the scene.
	_add_lamp_light(Vector3(3.0, 1.15, -3.85), Color(1.0, 0.68, 0.38), 0.7, 3.4)
	# Ink and old paper.
	_add_bottle(Vector3(1.85, desk_top, -3.6), Color(0.14, 0.18, 0.36), Color(0.15, 0.12, 0.1), 0.07, 0.03)
	var pen := _add_detail_box(Vector3(2.3, desk_top + 0.006, -3.55), Vector3(0.14, 0.012, 0.012), Color(0.12, 0.1, 0.1))
	pen.rotation.y = 0.5
	_add_papers(Vector3(2.8, desk_top, -3.55), Color(0.93, 0.88, 0.76), [Vector3(0.0, 0.0, 0.1), Vector3(0.03, 0.02, -0.2), Vector3(-0.02, -0.03, 0.35)])
	_add_photo_frame(Vector3(2.95, desk_top, -4.45), 0.3, Color(0.42, 0.28, 0.18), Color(0.86, 0.66, 0.5))
	var crumples: Array[Vector3] = [Vector3(1.0, 0.0, -3.0), Vector3(0.62, 0.0, -3.5), Vector3(3.45, 0.0, -2.8)]
	for crumple in crumples:
		_add_sphere(crumple + Vector3(0.0, 0.035, 0.0), Vector3(0.075, 0.065, 0.07), Color(0.92, 0.89, 0.8), self, "CrumpledPaper")
	# The bed you can sit on: pillow, a throw, a book.
	_add_sphere(Vector3(-4.0, bed_top + 0.08, -3.9), Vector3(0.62, 0.16, 0.4), Color(0.93, 0.88, 0.8), self, "Pillow")
	_add_folded_blanket(Vector3(-2.6, bed_top, -3.3), Vector3(0.9, 0.05, 1.1), Color(0.72, 0.42, 0.3), 0.1)
	_add_open_book(Vector3(-3.2, bed_top + 0.004, -3.0), -0.4, Color(0.4, 0.3, 0.22))
	_add_shoe_pair(Vector3(-1.5, 0.0, -2.4), Color(0.5, 0.32, 0.22), 0.4)
	# Foreground.
	_add_door_on_front_wall(3.5, Color(0.55, 0.36, 0.22))
	_add_floor_cushion(Vector3(-3.3, 0.0, 2.3), Color(0.8, 0.52, 0.34))
	# Life: curtain in the late breeze, dust in the low sun.
	_add_swaying_sheer(Vector3(-3.8, 2.3, -5.82), Vector2(2.3, 1.55))
	_pulse_light(get_node_or_null("StringLightGlow") as Light3D, 0.45, 0.6, 2.6)
	_add_dust_motes(Vector3(-1.5, 2.0, -3.0), Vector3(3.5, 1.4, 2.5), 36, Color(1.0, 0.84, 0.58))
	_add_ambient_sound(Vector3(2.2, 1.2, -4.0), 0.05, 2.4)

# --- Shared resources ------------------------------------------------------

func _box_mesh(size: Vector3) -> BoxMesh:
	var key := "box_%s" % [size]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh_cache[key] = mesh
	return mesh

func _cylinder_mesh(radius: float, height: float, segments: int = 64) -> CylinderMesh:
	var key := "cylinder_%s_%s_%s" % [radius, height, segments]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	_mesh_cache[key] = mesh
	return mesh

func _unit_sphere_mesh() -> SphereMesh:
	if _mesh_cache.has("unit_sphere"):
		return _mesh_cache["unit_sphere"]
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	_mesh_cache["unit_sphere"] = mesh
	return mesh

func _glow_material(color: Color, energy: float = 1.5) -> StandardMaterial3D:
	var key := "glow_%s_%s" % [color.to_html(), energy]
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	_material_cache[key] = material
	return material

## Soft round dot used by the focus glow and the dust motes.
func _soft_dot_texture() -> GradientTexture2D:
	if _soft_dot != null:
		return _soft_dot
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.4, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	_soft_dot = texture
	return texture

# --- Atmosphere --------------------------------------------------------------

## A very light warm vignette, like the edges of a memory.
func _add_vignette(layer: CanvasLayer) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.1, 0.05, 0.02, 0.0))
	gradient.set_color(1, Color(0.1, 0.05, 0.02, 0.38))
	gradient.add_point(0.62, Color(0.1, 0.05, 0.02, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	texture.width = 256
	texture.height = 256
	var vignette := TextureRect.new()
	vignette.name = "MemoryVignette"
	vignette.texture = texture
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(vignette)

## Soft shadows from the room's brightest lamp or window light.
func _soften_key_light_shadows() -> void:
	var key_light: OmniLight3D = null
	for child in get_children():
		var omni := child as OmniLight3D
		if omni == null or omni.name == "StringLightGlow":
			continue
		if key_light == null or omni.light_energy > key_light.light_energy:
			key_light = omni
	if key_light != null:
		key_light.shadow_enabled = true
		key_light.light_size = 0.3
		key_light.shadow_blur = 1.5

func _find_omni_near(target: Vector3) -> OmniLight3D:
	for child in get_children():
		var omni := child as OmniLight3D
		if omni != null and omni.position.distance_to(target) < 0.05:
			return omni
	return null

func _add_lamp_light(position: Vector3, color: Color, energy: float, light_range: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = "DeskLampGlow"
	lamp.position = position
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = light_range
	add_child(lamp)
	return lamp

func _pulse_light(light: Light3D, low: float, high: float, seconds: float) -> void:
	if light == null:
		return
	var tween := create_tween().set_loops()
	tween.tween_property(light, "light_energy", high, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(light, "light_energy", low, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## A gently pulsing glow so the player can find the memory object.
func _add_focus_glow(position: Vector3, radius: float, strength: float = 1.0, billboard: bool = true) -> MeshInstance3D:
	var glow := MeshInstance3D.new()
	glow.name = "FocusGlow"
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * radius * 2.0
	glow.mesh = mesh
	glow.position = position
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if billboard:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = _soft_dot_texture()
	var low := 0.16 * strength
	var high := 0.42 * strength
	material.albedo_color = Color(1.0, 0.8, 0.52, low)
	glow.material_override = material
	add_child(glow)
	var tween := create_tween().set_loops()
	tween.tween_property(material, "albedo_color:a", high, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(material, "albedo_color:a", low, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return glow

func _add_dust_motes(center: Vector3, extents: Vector3, amount: int, tint: Color, mote_size: float = 0.018) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "DustMotes"
	particles.position = center
	particles.amount = amount
	particles.lifetime = 9.0
	particles.preprocess = 9.0
	particles.visibility_aabb = AABB(-extents - Vector3.ONE, (extents + Vector3.ONE) * 2.0)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = extents
	process.direction = Vector3(0.2, 1.0, 0.0)
	process.spread = 180.0
	process.initial_velocity_min = 0.01
	process.initial_velocity_max = 0.05
	process.gravity = Vector3(0.0, -0.004, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 1))
	fade.add_point(0.75, Color(1, 1, 1, 1))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	particles.process_material = process
	var mote := QuadMesh.new()
	mote.size = Vector2.ONE * mote_size
	var mote_material := StandardMaterial3D.new()
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote_material.vertex_color_use_as_albedo = true
	mote_material.albedo_texture = _soft_dot_texture()
	mote_material.albedo_color = Color(tint.r, tint.g, tint.b, 0.55)
	mote.material = mote_material
	particles.draw_pass_1 = mote
	add_child(particles)
	return particles

func _music_stream() -> AudioStream:
	for extension in ["ogg", "wav", "mp3"]:
		var path: String = MUSIC_FOLDER + scene_id + "." + extension
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null

## Soft music under the whole visit: fades in, loops seamlessly, fades out as
## the memory ends.
func _start_background_music() -> void:
	var stream := _music_stream()
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif "loop" in stream:
		stream.set("loop", true)
	_music = AudioStreamPlayer.new()
	_music.name = "BackgroundMusic"
	_music.stream = stream
	_music.volume_db = -40.0
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", MUSIC_VOLUME_DB, 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _fade_out_music(seconds: float) -> void:
	if is_instance_valid(_music):
		create_tween().tween_property(_music, "volume_db", -60.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

## Plays res://audio/ambience/<scene_id>.ogg (or .wav/.mp3) when that file
## exists; otherwise a soft generated room-tone placeholder.
func _add_ambient_sound(position: Vector3, smoothing: float, gain: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = "AmbientSound"
	player.position = position
	player.stream = _load_ambience(smoothing, gain)
	player.volume_db = -22.0 if player.stream.resource_path.is_empty() else -12.0
	if _music_stream() != null:
		# Music carries the mood; the generated hush just sits far beneath it.
		player.volume_db -= 12.0
	player.unit_size = 6.0
	player.max_distance = 40.0
	player.autoplay = true
	add_child(player)
	return player

func _load_ambience(smoothing: float, gain: float) -> AudioStream:
	for extension in ["ogg", "wav", "mp3"]:
		var path: String = AMBIENCE_FOLDER + scene_id + "." + extension
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				if "loop" in stream:
					stream.set("loop", true)
				return stream
	return _make_placeholder_ambience(smoothing, gain)

## Filtered noise loop. Lower smoothing = deeper, softer rumble.
func _make_placeholder_ambience(smoothing: float, gain: float) -> AudioStreamWAV:
	var mix_rate := 22050
	var length := mix_rate * 4
	var crossfade := int(mix_rate * 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(scene_id)
	var samples := PackedFloat32Array()
	samples.resize(length + crossfade)
	var value := 0.0
	for i in samples.size():
		value = lerpf(value, rng.randf_range(-1.0, 1.0), smoothing)
		samples[i] = value
	# Blend the tail into the head so the loop point has no click.
	for i in crossfade:
		var t := float(i) / float(crossfade)
		samples[i] = samples[i] * t + samples[length + i] * (1.0 - t)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = length
	return stream

## A sheer curtain panel hanging from the top of a window, swaying slowly.
func _add_swaying_sheer(window_position: Vector3, window_size: Vector2) -> void:
	var pivot := Node3D.new()
	pivot.name = "SwayingSheer"
	pivot.position = window_position + Vector3(-window_size.x * 0.22, window_size.y * 0.5 + 0.08, 0.2)
	add_child(pivot)
	var sheer := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(window_size.x * 0.55, window_size.y + 0.12)
	sheer.mesh = mesh
	sheer.position = Vector3(0.0, -mesh.size.y * 0.5, 0.0)
	sheer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 0.95, 0.86, 0.22)
	sheer.material_override = material
	pivot.add_child(sheer)
	var tween := create_tween().set_loops()
	tween.tween_property(pivot, "rotation:x", -0.09, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(pivot, "rotation:x", -0.015, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# --- Props -------------------------------------------------------------------

func _prop_root(position: Vector3, rotation_y: float, prop_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = prop_name
	root.position = position
	root.rotation.y = rotation_y
	add_child(root)
	return root

func _part_box(parent: Node3D, local_position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _box_mesh(size)
	part.position = local_position
	part.material_override = _material(color)
	parent.add_child(part)
	return part

func _part_cylinder(parent: Node3D, local_position: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _cylinder_mesh(radius, height, 16)
	part.position = local_position
	part.material_override = _material(color)
	parent.add_child(part)
	return part

func _part_sphere(parent: Node3D, local_position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _unit_sphere_mesh()
	part.position = local_position
	part.scale = size
	part.material_override = _material(color)
	parent.add_child(part)
	return part

func _add_hairclip_prop(position: Vector3, rotation_y: float) -> void:
	var clip := MeshInstance3D.new()
	clip.name = "MemoryHairclip"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.17, 0.17)
	clip.mesh = mesh
	clip.position = position
	clip.rotation = Vector3(-PI / 2.0, rotation_y, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://assets/hairclip.png") as Texture2D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.4
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.4
	clip.material_override = material
	add_child(clip)

func _add_mug(position: Vector3, color: Color, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "Mug")
	_part_cylinder(root, Vector3(0.0, 0.045, 0.0), 0.045, 0.09, color)
	_part_cylinder(root, Vector3(0.0, 0.086, 0.0), 0.04, 0.006, Color(0.36, 0.22, 0.14))
	_part_box(root, Vector3(0.052, 0.045, 0.0), Vector3(0.014, 0.05, 0.03), color)

func _add_bottle(position: Vector3, body_color: Color, cap_color: Color, height: float, radius: float) -> void:
	var root := _prop_root(position, 0.0, "Bottle")
	_part_cylinder(root, Vector3(0.0, height * 0.4, 0.0), radius, height * 0.8, body_color)
	_part_cylinder(root, Vector3(0.0, height * 0.9, 0.0), radius * 0.55, height * 0.2, cap_color)
	_part_box(root, Vector3(0.0, height * 0.4, radius * 0.92), Vector3(radius * 1.2, height * 0.35, 0.01), body_color.lightened(0.35))

func _add_hand_mirror(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "HandMirror")
	_part_cylinder(root, Vector3(0.0, 0.006, 0.0), 0.07, 0.012, Color(0.86, 0.7, 0.5))
	_part_cylinder(root, Vector3(0.0, 0.013, 0.0), 0.058, 0.004, Color(0.82, 0.86, 0.88))
	_part_box(root, Vector3(0.12, 0.006, 0.0), Vector3(0.11, 0.012, 0.025), Color(0.86, 0.7, 0.5))

func _add_plate_with_toast(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "Breakfast")
	_part_cylinder(root, Vector3(0.0, 0.008, 0.0), 0.12, 0.015, Color(0.95, 0.93, 0.88))
	var toast := _part_box(root, Vector3(0.02, 0.024, 0.0), Vector3(0.1, 0.016, 0.1), Color(0.82, 0.58, 0.3))
	toast.rotation.y = 0.3
	_part_box(root, Vector3(-0.03, 0.036, 0.02), Vector3(0.09, 0.012, 0.09), Color(0.86, 0.64, 0.34))

func _add_shoe_pair(position: Vector3, color: Color, rotation_y: float, shoe_scale: float = 1.0) -> void:
	var root := _prop_root(position, rotation_y, "Shoes")
	root.scale = Vector3.ONE * shoe_scale
	var sides: Array[float] = [-1.0, 1.0]
	for side in sides:
		var shoe_offset := Vector3(side * 0.075, 0.0, side * 0.03)
		var sole := _part_box(root, shoe_offset + Vector3(0.0, 0.012, 0.0), Vector3(0.1, 0.024, 0.27), color.darkened(0.45))
		sole.rotation.y = side * 0.08
		var upper := _part_box(root, shoe_offset + Vector3(0.0, 0.05, 0.03), Vector3(0.095, 0.06, 0.19), color)
		upper.rotation.y = side * 0.08

func _add_papers(position: Vector3, color: Color, layout: Array) -> void:
	for i in layout.size():
		var entry: Vector3 = layout[i]
		var sheet := _add_detail_box(position + Vector3(entry.x, 0.002 + i * 0.002, entry.y), Vector3(0.21, 0.002, 0.29), color)
		sheet.rotation.y = entry.z

func _add_folded_blanket(position: Vector3, size: Vector3, color: Color, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "FoldedBlanket")
	for layer_index in range(3):
		var layer_color := color if layer_index % 2 == 0 else color.darkened(0.08)
		_part_box(root, Vector3(layer_index * 0.012, size.y * (layer_index + 0.5), -layer_index * 0.01), size, layer_color)

func _add_photo_frame(position: Vector3, rotation_y: float, frame_color: Color, photo_color: Color) -> void:
	var root := _prop_root(position, rotation_y, "PhotoFrame")
	var frame := _part_box(root, Vector3(0.0, 0.1, 0.0), Vector3(0.16, 0.2, 0.02), frame_color)
	frame.rotation.x = -0.18
	var photo := _part_box(root, Vector3(0.0, 0.1, 0.012), Vector3(0.12, 0.15, 0.004), photo_color)
	photo.rotation.x = -0.18

func _add_door_on_front_wall(x: float, door_color: Color) -> void:
	var z := 5.88
	var trim := Color(0.91, 0.84, 0.68)
	_add_detail_box(Vector3(x, 1.05, z), Vector3(1.0, 2.1, 0.05), door_color)
	_add_detail_box(Vector3(x, 2.14, z - 0.01), Vector3(1.16, 0.08, 0.06), trim)
	_add_detail_box(Vector3(x - 0.54, 1.07, z - 0.01), Vector3(0.08, 2.14, 0.06), trim)
	_add_detail_box(Vector3(x + 0.54, 1.07, z - 0.01), Vector3(0.08, 2.14, 0.06), trim)
	_add_detail_box(Vector3(x, 1.5, z - 0.03), Vector3(0.7, 0.7, 0.02), door_color.lightened(0.06))
	_add_detail_box(Vector3(x, 0.6, z - 0.03), Vector3(0.7, 0.8, 0.02), door_color.lightened(0.06))
	_add_sphere(Vector3(x + 0.36, 1.0, z - 0.06), Vector3.ONE * 0.06, Color(0.85, 0.7, 0.4), self, "DoorKnob")

func _add_coat_on_hook(position: Vector3, color: Color) -> void:
	_add_detail_box(position, Vector3(0.05, 0.05, 0.08), Color(0.35, 0.25, 0.18))
	_add_detail_box(position + Vector3(0.0, -0.45, -0.08), Vector3(0.44, 0.78, 0.1), color)
	_add_sphere(position + Vector3(0.0, -0.1, -0.08), Vector3(0.46, 0.16, 0.12), color.lightened(0.05), self, "CoatShoulders")

## Returns the height of the table top.
func _add_small_table(position: Vector3, top_size: Vector2, height: float, color: Color) -> float:
	var root := _prop_root(position, 0.0, "SmallTable")
	_part_box(root, Vector3(0.0, height - 0.02, 0.0), Vector3(top_size.x, 0.04, top_size.y), color)
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for corner in corners:
		var leg_position := Vector3(corner.x * (top_size.x * 0.5 - 0.04), (height - 0.04) * 0.5, corner.y * (top_size.y * 0.5 - 0.04))
		_part_box(root, leg_position, Vector3(0.04, height - 0.04, 0.04), color.darkened(0.15))
	return position.y + height

func _add_wall_calendar(position: Vector3) -> void:
	_add_detail_box(position, Vector3(0.03, 0.62, 0.46), Color(0.95, 0.92, 0.84))
	_add_detail_box(position + Vector3(0.02, 0.24, 0.0), Vector3(0.02, 0.12, 0.46), Color(0.78, 0.36, 0.28))
	_add_detail_box(position + Vector3(0.02, 0.08, 0.0), Vector3(0.02, 0.16, 0.36), Color(0.58, 0.72, 0.6))
	for row in range(3):
		_add_detail_box(position + Vector3(0.02, -0.06 - row * 0.07, 0.0), Vector3(0.015, 0.012, 0.36), Color(0.7, 0.66, 0.6))

func _add_candle(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "Candle")
	_part_cylinder(root, Vector3(0.0, 0.005, 0.0), 0.06, 0.01, Color(0.75, 0.6, 0.4))
	_part_cylinder(root, Vector3(0.0, 0.06, 0.0), 0.03, 0.1, Color(0.96, 0.9, 0.78))
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	flame.mesh = _unit_sphere_mesh()
	flame.scale = Vector3(0.024, 0.07, 0.024)
	flame.position = Vector3(0.0, 0.14, 0.0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.material_override = _glow_material(Color(1.0, 0.7, 0.3), 4.0)
	root.add_child(flame)
	var tween := create_tween().set_loops()
	tween.tween_property(flame, "scale", Vector3(0.022, 0.078, 0.022), 0.18)
	tween.tween_property(flame, "scale", Vector3(0.026, 0.062, 0.026), 0.27)
	tween.tween_property(flame, "scale", Vector3(0.023, 0.074, 0.023), 0.22)
	tween.tween_property(flame, "scale", Vector3(0.024, 0.07, 0.024), 0.31)

func _add_dropped_jeans(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "Jeans")
	var denim := Color(0.28, 0.36, 0.52)
	_part_box(root, Vector3(0.0, 0.02, -0.18), Vector3(0.36, 0.04, 0.16), denim)
	var left_leg := _part_box(root, Vector3(-0.1, 0.015, 0.15), Vector3(0.15, 0.03, 0.55), denim)
	left_leg.rotation.y = 0.12
	var right_leg := _part_box(root, Vector3(0.14, 0.015, 0.12), Vector3(0.15, 0.03, 0.5), denim.darkened(0.06))
	right_leg.rotation.y = -0.35

func _add_open_book(position: Vector3, rotation_y: float, cover_color: Color) -> void:
	var root := _prop_root(position, rotation_y, "OpenBook")
	_part_box(root, Vector3(0.0, 0.004, 0.0), Vector3(0.42, 0.008, 0.28), cover_color)
	var left_page := _part_box(root, Vector3(-0.1, 0.014, 0.0), Vector3(0.19, 0.012, 0.26), Color(0.95, 0.92, 0.84))
	left_page.rotation.z = 0.08
	var right_page := _part_box(root, Vector3(0.1, 0.014, 0.0), Vector3(0.19, 0.012, 0.26), Color(0.95, 0.92, 0.84))
	right_page.rotation.z = -0.08

func _add_floor_cushion(position: Vector3, color: Color) -> void:
	_add_sphere(position + Vector3(0.0, 0.09, 0.0), Vector3(0.6, 0.18, 0.6), color, self, "FloorCushion")

func _add_pencil_shavings(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "PencilShavings")
	var curls := [
		[Vector3(0.0, 0.004, 0.0), Color(0.86, 0.68, 0.46)],
		[Vector3(0.035, 0.004, 0.02), Color(0.86, 0.3, 0.26)],
		[Vector3(-0.03, 0.004, 0.03), Color(0.86, 0.68, 0.46)],
		[Vector3(0.015, 0.006, -0.03), Color(0.3, 0.5, 0.75)],
		[Vector3(-0.045, 0.004, -0.015), Color(0.86, 0.68, 0.46)],
	]
	for curl in curls:
		var curl_position: Vector3 = curl[0]
		var curl_color: Color = curl[1]
		_part_sphere(root, curl_position, Vector3(0.03, 0.008, 0.024), curl_color)

func _add_brush_cup(position: Vector3) -> void:
	_add_mug(position, Color(0.86, 0.9, 0.92), 1.0)
	var brush_colors: Array[Color] = [Color(0.8, 0.3, 0.22), Color(0.95, 0.75, 0.3), Color(0.3, 0.55, 0.42)]
	for index in range(brush_colors.size()):
		var tip := position + Vector3((index - 1) * 0.02, 0.2, (index % 2) * 0.015)
		_add_rod_between(position + Vector3((index - 1) * 0.01, 0.04, 0.0), tip, 0.006, brush_colors[index])

func _add_drawing_on_floor(position: Vector3, rotation_y: float, doodle_color: Color) -> void:
	var root := _prop_root(position, rotation_y, "FloorDrawing")
	_part_box(root, Vector3(0.0, 0.001, 0.0), Vector3(0.3, 0.002, 0.21), Color(0.96, 0.94, 0.88))
	_part_sphere(root, Vector3(-0.05, 0.003, 0.02), Vector3(0.09, 0.002, 0.07), doodle_color)
	_part_box(root, Vector3(0.06, 0.003, -0.03), Vector3(0.1, 0.002, 0.03), doodle_color.darkened(0.2))

func _add_crayons(position: Vector3) -> void:
	var root := _prop_root(position, 0.0, "Crayons")
	var crayons := [
		[Vector3(0.0, 0.01, 0.0), 0.2, Color(0.85, 0.25, 0.22)],
		[Vector3(0.05, 0.01, 0.06), 1.1, Color(0.95, 0.75, 0.2)],
		[Vector3(-0.07, 0.01, 0.04), -0.6, Color(0.25, 0.5, 0.8)],
		[Vector3(0.1, 0.01, -0.05), 2.4, Color(0.3, 0.62, 0.36)],
		[Vector3(-0.02, 0.01, -0.09), 0.9, Color(0.6, 0.35, 0.68)],
	]
	for crayon in crayons:
		var crayon_position: Vector3 = crayon[0]
		var spin: float = crayon[1]
		var crayon_color: Color = crayon[2]
		var stick := _part_cylinder(root, crayon_position, 0.01, 0.09, crayon_color)
		stick.rotation = Vector3(0.0, spin, PI / 2.0)

func _add_backpack(position: Vector3, rotation_y: float, color: Color) -> void:
	var root := _prop_root(position, rotation_y, "Backpack")
	_part_box(root, Vector3(0.0, 0.21, 0.0), Vector3(0.34, 0.42, 0.18), color)
	_part_sphere(root, Vector3(0.0, 0.42, 0.0), Vector3(0.34, 0.1, 0.18), color)
	_part_box(root, Vector3(0.0, 0.14, 0.11), Vector3(0.26, 0.16, 0.06), color.darkened(0.12))
	_part_box(root, Vector3(0.0, 0.44, -0.02), Vector3(0.12, 0.05, 0.03), color.darkened(0.3))

func _add_toy_blocks(position: Vector3) -> void:
	var root := _prop_root(position, 0.4, "ToyBlocks")
	var blocks := [
		[Vector3(0.0, 0.06, 0.0), 0.0, Color(0.9, 0.45, 0.38)],
		[Vector3(0.15, 0.06, 0.05), 0.4, Color(0.42, 0.62, 0.86)],
		[Vector3(0.05, 0.18, 0.02), 0.2, Color(0.95, 0.8, 0.38)],
		[Vector3(-0.2, 0.06, 0.12), -0.5, Color(0.5, 0.74, 0.5)],
	]
	for block in blocks:
		var block_position: Vector3 = block[0]
		var spin: float = block[1]
		var block_color: Color = block[2]
		var cube := _part_box(root, block_position, Vector3.ONE * 0.12, block_color)
		cube.rotation.y = spin

func _add_star_mobile(position: Vector3) -> void:
	var pivot := _prop_root(position, 0.0, "StarMobile")
	var wood := Color(0.7, 0.55, 0.4)
	var string_length := 4.0 - position.y
	_part_box(pivot, Vector3(0.0, string_length * 0.5, 0.0), Vector3(0.008, string_length, 0.008), wood)
	_part_box(pivot, Vector3.ZERO, Vector3(0.7, 0.02, 0.02), wood)
	_part_box(pivot, Vector3.ZERO, Vector3(0.02, 0.02, 0.7), wood)
	for index in range(4):
		var angle := float(index) * TAU / 4.0
		var tip := Vector3(cos(angle) * 0.34, 0.0, sin(angle) * 0.34)
		var drop := 0.18 + 0.08 * float(index % 2)
		_part_box(pivot, tip + Vector3(0.0, -drop * 0.5, 0.0), Vector3(0.006, drop, 0.006), wood)
		var star_center := tip + Vector3(0.0, -drop - 0.06, 0.0)
		_part_box(pivot, star_center, Vector3(0.12, 0.035, 0.02), Color(0.95, 0.8, 0.42))
		_part_box(pivot, star_center, Vector3(0.035, 0.12, 0.02), Color(0.95, 0.8, 0.42))
	var tween := create_tween().set_loops()
	tween.tween_property(pivot, "rotation:y", TAU, 36.0).from(0.0)

## Cool grey-blue overcast discs + a soft rain-day OmniLight. Used in the painting scene.
func _add_rain_light(window_position: Vector3) -> void:
	_add_wall_disc(window_position + Vector3(0.3, 0.2, 0.09), 0.22, Color(0.72, 0.80, 0.88))
	_add_wall_disc(window_position + Vector3(-0.1, 0.1, 0.09), 0.18, Color(0.65, 0.74, 0.84))
	var rain_light := OmniLight3D.new()
	rain_light.name = "RainWindowLight"
	rain_light.position = window_position + Vector3(0.0, 0.0, 1.0)
	rain_light.light_color = Color(0.72, 0.84, 0.95)
	rain_light.light_energy = 0.65
	rain_light.omni_range = 7.0
	rain_light.shadow_enabled = false
	add_child(rain_light)

## Wooden three-legged easel with a wet rainbow-landscape canvas drying on it.
func _add_easel(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "PaintingEasel")
	root.scale = Vector3.ONE * 1.25
	var wood := Color(0.52, 0.34, 0.2)
	var ll := _part_cylinder(root, Vector3(-0.22, 0.65, 0.0), 0.015, 1.3, wood)
	ll.rotation.z = 0.13
	var lr := _part_cylinder(root, Vector3(0.22, 0.65, 0.0), 0.015, 1.3, wood)
	lr.rotation.z = -0.13
	var lb := _part_cylinder(root, Vector3(0.0, 0.62, 0.22), 0.015, 1.24, wood)
	lb.rotation.x = -0.22
	_part_box(root, Vector3(0.0, 1.05, 0.0), Vector3(0.52, 0.025, 0.028), wood)
	_part_box(root, Vector3(0.0, 0.5, 0.0), Vector3(0.46, 0.025, 0.028), wood)
	_part_box(root, Vector3(0.0, 0.42, 0.0), Vector3(0.52, 0.04, 0.07), wood)
	var canvas := _part_box(root, Vector3(0.0, 0.70, -0.015), Vector3(0.5, 0.56, 0.018), Color(0.95, 0.9, 0.82))
	canvas.material_override = _glow_material(Color(0.96, 0.92, 0.84), 0.35)
	var band_colors: Array[Color] = [
		Color(0.9, 0.35, 0.22),
		Color(0.98, 0.65, 0.18),
		Color(0.86, 0.72, 0.28),
		Color(0.3, 0.58, 0.44),
		Color(0.28, 0.5, 0.78),
		Color(0.5, 0.35, 0.72),
	]
	for idx in range(band_colors.size()):
		var band_y := 0.95 - idx * 0.082
		_part_box(root, Vector3(0.0, band_y, -0.025), Vector3(0.48, 0.078, 0.004), band_colors[idx])

## Folded newspaper used as a drop cloth, speckled with dried paint spots.
func _add_newspaper_flat(position: Vector3, rotation_y: float) -> void:
	var root := _prop_root(position, rotation_y, "Newspaper")
	var paper := Color(0.91, 0.87, 0.78)
	_part_box(root, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.003, 0.4), paper)
	_part_box(root, Vector3(0.14, 0.003, 0.0), Vector3(0.27, 0.003, 0.4), paper.darkened(0.06))
	_part_box(root, Vector3(0.0, 0.004, 0.0), Vector3(0.01, 0.004, 0.4), paper.darkened(0.14))
	var spots: Array = [
		[Vector3(-0.08, 0.006, -0.12), Color(0.9, 0.3, 0.2, 0.75)],
		[Vector3(0.06, 0.006, 0.1), Color(0.3, 0.55, 0.85, 0.7)],
		[Vector3(-0.04, 0.006, 0.0), Color(0.95, 0.72, 0.2, 0.7)],
		[Vector3(0.11, 0.006, -0.06), Color(0.3, 0.68, 0.42, 0.7)],
		[Vector3(-0.1, 0.006, 0.14), Color(0.78, 0.3, 0.72, 0.65)],
	]
	for spot: Array in spots:
		var sp: Vector3 = spot[0]
		var sc: Color = spot[1]
		_part_sphere(root, sp, Vector3(0.025, 0.004, 0.025), sc)

## Small unframed paper sheet taped to a wall, with a simple crayon drawing.
func _add_kid_wall_paper(position: Vector3, paper_size: Vector2, paper_color: Color, art_color: Color) -> void:
	_add_detail_box(position, Vector3(paper_size.x, paper_size.y, 0.02), paper_color)
	_add_wall_disc(position + Vector3(0.0, paper_size.y * 0.2, 0.025), paper_size.x * 0.22, art_color)
	_add_detail_box(position + Vector3(0.0, -paper_size.y * 0.15, 0.025),
		Vector3(paper_size.x * 0.55, paper_size.y * 0.12, 0.02), art_color.lerp(Color(0.3, 0.72, 0.42), 0.4))
	for tape_x: float in [-paper_size.x * 0.38, paper_size.x * 0.38]:
		_add_detail_box(position + Vector3(tape_x, paper_size.y * 0.42, 0.03),
			Vector3(0.1, 0.05, 0.015), Color(0.96, 0.84, 0.62, 0.8))

## Thin falling rain streaks rendered as a GPU particle system on the window glass.
func _add_rain_on_window(window_position: Vector3, window_size: Vector2) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "WindowRain"
	particles.position = window_position + Vector3(0.0, window_size.y * 0.5, 0.1)
	particles.amount = 48
	particles.lifetime = 1.0
	particles.preprocess = 2.0
	particles.visibility_aabb = AABB(
		Vector3(-window_size.x * 0.5 - 0.2, -window_size.y - 0.2, -0.2),
		Vector3(window_size.x + 0.4, window_size.y + 0.6, 0.4)
	)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(window_size.x * 0.5, 0.04, 0.01)
	process.direction = Vector3(0.0, -1.0, 0.0)
	process.spread = 3.0
	process.initial_velocity_min = 1.6
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0.0, -6.0, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.08, Color(1, 1, 1, 0.65))
	fade.add_point(0.88, Color(1, 1, 1, 0.5))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	particles.process_material = process
	var streak_mesh := QuadMesh.new()
	streak_mesh.size = Vector2(0.004, 0.08)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.72, 0.84, 0.95, 0.5)
	streak_mesh.material = mat
	particles.draw_pass_1 = streak_mesh
	add_child(particles)
