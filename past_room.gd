extends Control

@onready var clock_label: Label = $ClockLabel
@onready var memory_label: Label = $MemoryLabel

var _choice_open := false
var _warning_shown := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var object_id := GameState.chosen_object
	memory_label.text = _memory_title(object_id)
	GameState.time_up.connect(_on_time_up)
	await Dialogue.play("past_rule")
	await Dialogue.play("sister_hi")
	await _play_object_memory(object_id)

	var choice := await Dialogue.show_choices(StoryData.CHOICES["sister"])
	match choice:
		0:
			await Dialogue.play("say_love")
		1:
			await Dialogue.play("sit_with")
		2:
			await Dialogue.play("try_change")
	await Dialogue.play("sister_after")

func _process(_delta: float) -> void:
	if GameState.past_active:
		var seconds := maxi(0, ceili(GameState.past_time_left))
		clock_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]
		if GameState.past_time_left <= 15.0 and not _warning_shown:
			_warning_shown = true
			Dialogue.play("time_warning")
	else:
		clock_label.text = "00:00"

func _memory_title(object_id: String) -> String:
	match object_id:
		"hairclip":
			return "Rainy afternoon - Hairclip"
		"sweater":
			return "Movie night - Sweater"
		"painting":
			return "The rainy painting afternoon"
		"teddy_bear":
			return "The night I could not sleep"
		"cassette":
			return "The ride in the old car"
		"letter":
			return "The summer we were apart"
		_:
			return "One more moment"

func _play_object_memory(object_id: String) -> void:
	match object_id:
		"hairclip":
			await Dialogue.play("hairclip_room")
		"sweater":
			await Dialogue.play("sweater_room")
		"painting":
			await Dialogue.play("painting_room")
		_:
			await Dialogue.say("You", StoryData.OBJECT_MEMORIES[object_id][0])

func _on_time_up() -> void:
	if _choice_open:
		return
	_choice_open = true
	await Dialogue.play("time_up")
	var choice := await Dialogue.show_choices(StoryData.CHOICES["time_end"])
	if choice == 0:
		GameState.ending = GameState.chosen_object
		if GameState.trips_taken >= 2:
			GameState.ending = "late_closure:" + GameState.ending
		await Dialogue.play("let_go")
		await Fader.change_scene("res://endings.tscn")
	else:
		await Dialogue.play("refuse_leave")
		if GameState.available_objects.is_empty():
			GameState.ending = "stuck"
			await Fader.change_scene("res://endings.tscn")
		else:
			GameState.chosen_object = ""
			await Fader.change_scene("res://present_room.tscn")
