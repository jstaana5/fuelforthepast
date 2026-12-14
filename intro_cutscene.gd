extends Control

signal flyer_dismissed

@onready var flyer: TextureRect = $Flyer
@onready var warning_image: TextureRect = $WarningImage

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	flyer.hide()
	await Dialogue.play("intro_bond")
	await Dialogue.play("intro_loss")
	await Dialogue.play("flyer")
	flyer.show()
	await flyer_dismissed
	flyer.hide()

	var choice: int = await Dialogue.show_choices(StoryData.CHOICES["flyer"])
	match choice:
		0:
			flyer.hide()
			warning_image.show()
			await get_tree().create_timer(3.0).timeout
			await Fader.change_scene("res://present_room.tscn")
		1:
			GameState.ending = "unspoken"
			await Dialogue.play("ignore_flyer")
			await Fader.change_scene("res://endings.tscn")
		_:
			push_error("Unexpected flyer choice: %d" % choice)

func _unhandled_input(event: InputEvent) -> void:
	if not flyer.visible:
		return
	var pressed: bool = event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if pressed:
		get_viewport().set_input_as_handled()
		flyer_dismissed.emit()
