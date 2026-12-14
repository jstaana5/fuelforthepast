extends CanvasLayer

@export var overlay_path: NodePath = NodePath("Overlay")

@onready var _overlay: ColorRect = get_node(overlay_path)
var _tween: Tween


func _ready() -> void:
	_overlay.color = Color.BLACK
	_overlay.color.a = 0.0
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


func fade_out(duration: float) -> void:
	await _fade_to(1.0, duration)


func fade_in(duration: float) -> void:
	await _fade_to(0.0, duration)


func change_scene(path: String) -> void:
	await fade_out(0.5)
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Could not change scene to '%s' (error %d)." % [path, error])
		await fade_in(0.5)
		return
	await get_tree().process_frame
	await fade_in(0.5)


func _fade_to(alpha: float, duration: float) -> void:
	if duration < 0.0:
		push_error("Fade duration cannot be negative.")
		return
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_overlay, "color:a", alpha, duration)
	await _tween.finished
