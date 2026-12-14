extends Node3D
## First-person view for a seated passenger: the player can look around within
## a limited cone but cannot move. Joins the "player" group and exposes
## set_mouse_free() so the Dialogue autoload can free the mouse for choices.

@export var mouse_sensitivity := 0.003
## Total horizontal look range, centred on straight ahead.
@export_range(0.0, 180.0) var yaw_range_degrees := 100.0
## Total vertical look range, centred on rest_pitch_degrees.
@export_range(0.0, 120.0) var pitch_range_degrees := 60.0
## A slight downward tilt so the dashboard sits naturally in frame.
@export_range(-30.0, 30.0) var rest_pitch_degrees := -6.0

## Slow up-down sway of the car body, in metres. 0 disables it.
@export var bob_amount := 0.004
## Fast road buzz, in metres (about 2-3 pixels on screen). 0 disables it.
@export var vibration_amount := 0.0025

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _yaw := 0.0
var _pitch := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("player")
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_look()


func _process(delta: float) -> void:
	_time += delta
	var buzz := sin(_time * 17.3) * 0.6 + sin(_time * 29.1) * 0.4
	camera.v_offset = sin(_time * 1.7) * bob_amount + buzz * vibration_amount
	camera.h_offset = sin(_time * 21.7) * vibration_amount * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		var half_yaw := deg_to_rad(yaw_range_degrees * 0.5)
		var half_pitch := deg_to_rad(pitch_range_degrees * 0.5)
		_yaw = clampf(_yaw - motion.relative.x * mouse_sensitivity, -half_yaw, half_yaw)
		_pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, -half_pitch, half_pitch)
		_apply_look()
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_mouse_free(free: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED


func _apply_look() -> void:
	head.rotation = Vector3(deg_to_rad(rest_pitch_degrees) + _pitch, _yaw, 0.0)
