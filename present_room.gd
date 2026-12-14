extends Node3D

@onready var _console: ConsoleScreenHitArea = $ConsoleHitArea
@onready var _screen_ui: ConsoleScreenUI = $ConsoleViewport/ConsoleUI
@onready var _console_viewport: SubViewport = $ConsoleViewport
@onready var _output_area: Interactable = $ObjectOutputArea
@onready var _drop_box: Node3D = $ObjectDropBox
@onready var _drop_area: Interactable = $ObjectDropBox/DropArea
@onready var _hold_point: Node3D = $Player/Head/Camera3D/HoldPoint

var _screen_open := false
var _transitioning := false
var _pending_object := ""
var _held_visual: MeshInstance3D
var _hands_visual: Node3D
var _capsule_area: Interactable
const SCREEN_SIZE := Vector2(1024.0, 768.0)
const SCREEN_DIMENSIONS := Vector2(0.68, 0.62)

func _ready() -> void:
	GameState.chosen_object = ""
	if GameState.trips_taken == 0:
		GameState.story_flags["agreed_rules"] = false
		GameState.story_flags["objects_unlocked"] = false
	else:
		GameState.story_flags["agreed_rules"] = true
		GameState.story_flags["objects_unlocked"] = true
		GameState.offer_random_objects()
	GameState.story_flags["object_selected"] = false
	_screen_ui.set_objects(_get_available_objects())

	_console.interacted.connect(_on_console_interacted)
	_screen_ui.rules_decided.connect(_on_rules_decided)
	_screen_ui.object_confirmed.connect(_on_object_confirmed)
	_screen_ui.closed.connect(_on_object_cancelled)
	_output_area.interacted.connect(_on_output_interacted)
	_drop_area.interacted.connect(_on_drop_area_interacted)
	_set_area_active(_output_area, false)
	_set_area_active(_drop_area, false)
	_drop_box.hide()
	_create_screen_surface()
	_create_present_environment()

	if GameState.trips_taken == 0:
		await Dialogue.play("present_enter")
	else:
		await Dialogue.play("present_return")
	if GameState.story_flags.get("just_returned", false):
		GameState.story_flags["just_returned"] = false
		await _handle_section_five()

func _handle_section_five() -> void:
	await Dialogue.play("back_in_present")
	var choice := await Dialogue.show_choices(StoryData.CHOICES["present_choice"])
	if choice == 0:
		var scene_id: String = GameState.story_flags.get("last_scene", "")
		GameState.ending = "closure_" + scene_id
		GameState.story_flags["late_closure"] = GameState.trips_taken >= 2
		await Fader.change_scene("res://endings.tscn")
		return

	await Dialogue.play("loop_again")
	if _get_available_objects().is_empty():
		GameState.ending = "stuck"
		await Fader.change_scene("res://endings.tscn")
		return
	_open_screen()

func _get_available_objects() -> Array[String]:
	var available: Array[String] = []
	for object_id in GameState.offered_objects:
		if not GameState.used_objects.has(object_id):
			available.append(object_id)
	return available

func _create_screen_surface() -> void:
	var screen_mesh := QuadMesh.new()
	screen_mesh.size = Vector2(0.68, 0.62)

	var screen_material := StandardMaterial3D.new()
	screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_material.albedo_texture = $ConsoleViewport.get_texture()

	var screen_surface := MeshInstance3D.new()
	screen_surface.name = "ConsoleScreenSurface"
	screen_surface.position = Vector3(3.8, 1.35, -1.47)
	screen_surface.mesh = screen_mesh
	screen_surface.material_override = screen_material
	add_child(screen_surface)

func _create_present_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.04, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.24, 0.48, 0.55)
	environment.ambient_light_energy = 0.5
	environment.glow_enabled = true
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.08, 0.18, 0.22)
	environment.fog_density = 0.003
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

func _on_console_interacted() -> void:
	if _screen_open or _transitioning or not _pending_object.is_empty() or not GameState.chosen_object.is_empty():
		return
	if not GameState.story_flags.get("agreed_rules", false):
		_open_screen()
	elif GameState.story_flags.get("objects_unlocked", false):
		_open_screen()

func _open_screen() -> void:
	_screen_open = true
	_set_player_mouse_free(true)
	if GameState.story_flags.get("agreed_rules", false):
		_screen_ui.set_objects(_get_available_objects())
		_screen_ui.show_objects()
	else:
		_screen_ui.show_rules()

func _close_screen() -> void:
	_screen_open = false
	_screen_ui.close_to_idle()
	_set_player_mouse_free(false)

func _input(event: InputEvent) -> void:
	if not _screen_open or not event is InputEventMouse:
		return

	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		push_error("Cannot route console input without an active camera.")
		return

	var ray_origin := camera.project_ray_origin(event.position)
	var ray_direction := camera.project_ray_normal(event.position)
	var screen_normal := _console.global_transform.basis.z.normalized()
	var denominator := ray_direction.dot(screen_normal)
	if is_zero_approx(denominator):
		return

	var plane_distance := (_console.global_position - ray_origin).dot(screen_normal) / denominator
	if plane_distance < 0.0:
		return

	var local_position := _console.to_local(ray_origin + ray_direction * plane_distance)
	var screen_position := Vector2(
		(local_position.x / SCREEN_DIMENSIONS.x + 0.5) * SCREEN_SIZE.x,
		(0.5 - local_position.y / SCREEN_DIMENSIONS.y) * SCREEN_SIZE.y
	)
	screen_position.x = clampf(screen_position.x, 0.0, SCREEN_SIZE.x)
	screen_position.y = clampf(screen_position.y, 0.0, SCREEN_SIZE.y)

	var forwarded_event := event.duplicate() as InputEventMouse
	forwarded_event.position = screen_position
	forwarded_event.global_position = screen_position
	_console_viewport.push_input(forwarded_event)
	var right_drag_look := event is InputEventMouseMotion \
	and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not right_drag_look:
		get_viewport().set_input_as_handled()

func _set_player_mouse_free(free: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_mouse_free"):
			player.set_mouse_free(free)

func _on_rules_decided(agreed: bool) -> void:
	if not _screen_open or _transitioning:
		return
	_transitioning = true
	_close_screen()

	if not agreed:
		GameState.ending = "unspoken"
		await Dialogue.play("rules_declined")
		await Fader.change_scene("res://endings.tscn")
		return

	GameState.story_flags["agreed_rules"] = true
	await Dialogue.play("rules_accepted")
	await Dialogue.play("internal_surprise")
	await Dialogue.play("object_box_hint")
	GameState.story_flags["objects_unlocked"] = true
	_transitioning = false
	_open_screen()

func _on_object_confirmed(id: String) -> void:
	if not _screen_open or _transitioning:
		return
	if not _get_available_objects().has(id):
		push_error("The console selected an unavailable object: '%s'." % id)
		return
	if not StoryData.OBJECT_MEMORIES.has(id):
		push_error("Unexpected object selection: '%s'." % id)
		return

	_pending_object = id
	_close_screen()
	_set_area_active(_console, false)
	_spawn_output_object(id)

func _on_object_cancelled() -> void:
	if _screen_open and not _transitioning:
		_close_screen()

func _spawn_output_object(id: String) -> void:
	_held_visual = _make_object_visual(id, 0.42)
	if _held_visual == null:
		_pending_object = ""
		return

	_output_area.add_child(_held_visual)
	_held_visual.position.y = -0.18
	_set_area_active(_output_area, true)
	var tween := create_tween()
	tween.tween_property(_held_visual, "position:y", 0.0, 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_output_interacted() -> void:
	if _pending_object.is_empty() or _held_visual == null:
		return

	_set_area_active(_output_area, false)
	_held_visual.reparent(_hold_point, false)
	_held_visual.position = Vector3.ZERO
	_show_holding_hands()
	_drop_box.show()
	_drop_box.scale = Vector3(1.0, 0.05, 1.0)
	_set_area_active(_drop_area, true)
	var tween := create_tween()
	tween.tween_property(_drop_box, "scale", Vector3.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_drop_area_interacted() -> void:
	if _pending_object.is_empty() or _held_visual == null:
		return

	var object_id := _pending_object
	_pending_object = ""
	_held_visual.queue_free()
	_held_visual = null
	if _hands_visual != null:
		_hands_visual.queue_free()
		_hands_visual = null
	_set_area_active(_drop_area, false)
	var tween := create_tween()
	tween.tween_property(_drop_box, "scale", Vector3(1.0, 0.05, 1.0), 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tween.finished
	_drop_box.hide()
	_drop_box.scale = Vector3.ONE

	GameState.chosen_object = object_id
	if not GameState.used_objects.has(object_id):
		GameState.used_objects.append(object_id)
	GameState.available_objects.clear()
	for offered_id in GameState.offered_objects:
		if not GameState.used_objects.has(offered_id):
			GameState.available_objects.append(offered_id)
	GameState.story_flags["object_selected"] = true
	GameState.story_flags["object_dropped"] = true
	GameState.target_heart_rate = 110.0
	await Dialogue.play("object_box_confirm")
	await Dialogue.play("scan_start")
	await _play_scan_sweep()
	await Dialogue.play("scan_object_gone")
	await Dialogue.play("capsule_enter")
	_activate_capsule()

func _play_scan_sweep() -> void:
	var sweep := MeshInstance3D.new()
	sweep.name = "ObjectScanSweep"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.58, 0.025, 0.08)
	sweep.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.2, 0.9, 1.0, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.15, 0.8, 1.0)
	material.emission_energy_multiplier = 3.0
	sweep.material_override = material
	sweep.position = Vector3(0.0, 0.8, -0.35)
	_drop_box.add_child(sweep)

	var tween := create_tween()
	tween.tween_property(sweep, "position:z", 0.35, 0.7)
	await tween.finished
	sweep.queue_free()

func _activate_capsule() -> void:
	if _capsule_area != null:
		return
	_capsule_area = Interactable.new()
	_capsule_area.prompt_text = "Step inside the capsule"
	_capsule_area.collision_layer = 0
	_capsule_area.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 2.2, 1.8)
	shape.shape = box
	_capsule_area.add_child(shape)
	_capsule_area.position = $Capsule.position + Vector3(0.0, 1.5, 0.0)
	add_child(_capsule_area)
	_capsule_area.interacted.connect(_on_capsule_interacted)
	_capsule_area.body_entered.connect(_on_capsule_body_entered)

func _on_capsule_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_on_capsule_interacted()

func _on_capsule_interacted() -> void:
	if _capsule_area == null or GameState.chosen_object.is_empty():
		return
	_capsule_area.queue_free()
	_capsule_area = null
	await Dialogue.play("fumes")
	_start_capsule_effects()
	await get_tree().create_timer(1.2).timeout
	await Dialogue.play("watch_date")
	await _show_watch_date(StoryData.OBJECT_DATES[GameState.chosen_object])
	var seconds := int(GameState.OBJECTS[GameState.chosen_object]["seconds"])
	var time_message: Dictionary = StoryData.LINES["time_announce"][0]
	var time_line: String = time_message["text"] % [seconds / 60, seconds % 60]
	await Dialogue.say(str(time_message["who"]), time_line)
	await Dialogue.play("whispered_narration")
	GameState.trips_taken += 1
	GameState.start_past(GameState.chosen_object)
	var scenes := {
		"hairclip": "res://past_hairclip.tscn",
		"sweater": "res://past_sweater.tscn",
		"painting": "res://past_painting.tscn",
		"teddy_bear": "res://past_teddy_bear.tscn",
		"cassette": "res://past_cassette.tscn",
		"letter": "res://past_letter.tscn",
	}
	await Fader.change_scene(scenes[GameState.chosen_object])

func _start_capsule_effects() -> void:
	var particles := GPUParticles3D.new()
	particles.position = $Capsule.position + Vector3(0.0, 1.0, 0.0)
	particles.amount = 120
	particles.lifetime = 1.4
	particles.one_shot = true
	particles.emitting = true
	var material := ParticleProcessMaterial.new()
	material.direction = Vector3(0, 1, 0)
	material.spread = 70.0
	material.initial_velocity_min = 0.8
	material.initial_velocity_max = 1.8
	material.gravity = Vector3(0, 0.15, 0)
	particles.process_material = material
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.08, 0.08)
	particles.draw_pass_1 = mesh
	add_child(particles)
	particles.finished.connect(particles.queue_free)

	for player in get_tree().get_nodes_in_group("player"):
		var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
		if camera == null:
			continue
		var original_position := camera.position
		var tween := create_tween()
		for i in range(6):
			var shake := Vector3(randf_range(-0.035, 0.035), randf_range(-0.025, 0.025), 0.0)
			tween.tween_property(camera, "position", original_position + shake, 0.06)
		tween.tween_property(camera, "position", original_position, 0.08)

func _show_watch_date(date_text: String) -> void:
	var watch := CanvasLayer.new()
	watch.layer = 20
	add_child(watch)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -180.0
	panel.offset_right = 180.0
	panel.offset_top = -45.0
	panel.offset_bottom = 45.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.08, 0.12, 0.96)
	style.border_color = Color(0.25, 0.75, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", style)
	watch.add_child(panel)
	var label := Label.new()
	label.text = StoryData.WATCH_DATE_LABEL + "\n" + date_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(360, 90)
	label.add_theme_font_size_override("font_size", 24)
	panel.add_child(label)
	await get_tree().create_timer(1.8).timeout
	watch.queue_free()

func _show_holding_hands() -> void:
	_hands_visual = Node3D.new()
	_hands_visual.name = "HoldingHands"
	_hold_point.add_child(_hands_visual)

	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.72, 0.53, 0.42)
	skin_material.roughness = 0.9
	for side in [-1.0, 1.0]:
		var hand := MeshInstance3D.new()
		var hand_mesh := CapsuleMesh.new()
		hand_mesh.radius = 0.035
		hand_mesh.height = 0.18
		hand.mesh = hand_mesh
		hand.material_override = skin_material
		hand.position = Vector3(side * 0.14, -0.19, 0.025)
		hand.rotation.z = -side * 0.35
		_hands_visual.add_child(hand)

func _make_object_visual(id: String, max_dimension: float) -> MeshInstance3D:
	var texture := load(StoryData.OBJECT_IMAGE_PATHS[id]) as Texture2D
	if texture == null:
		push_error("Could not load object image for '%s'." % id)
		return null

	var texture_size := texture.get_size()
	var aspect_ratio := texture_size.x / texture_size.y
	var object_size := Vector2(max_dimension, max_dimension)
	if aspect_ratio > 1.0:
		object_size.y /= aspect_ratio
	else:
		object_size.x *= aspect_ratio

	var mesh := QuadMesh.new()
	mesh.size = object_size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = texture

	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return visual

func _set_area_active(area: Interactable, active: bool) -> void:
	area.collision_layer = 1 if active else 0
	area.monitoring = active
	area.monitorable = active
	area.input_ray_pickable = active
