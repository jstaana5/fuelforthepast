extends Control

const ENDINGS_FILE := "user://endings.cfg"
const TOTAL_ENDINGS := 8

@onready var ending_title: Label = $EndingTitle
@onready var ending_label: Label = $EndingLabel
@onready var final_label: Label = $FinalLabel
@onready var endings_found: Label = $EndingsFound
@onready var play_again: Button = $PlayAgain
@onready var quit_button: Button = $QuitButton

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ending_label.hide()
	final_label.hide()
	play_again.hide()
	quit_button.hide()
	play_again.pressed.connect(_play_again)
	quit_button.pressed.connect(_quit)

	var ending_key := GameState.ending
	if not StoryData.ENDINGS.has(ending_key):
		push_error("Unknown ending key: '%s'." % ending_key)
		ending_title.text = "STORY DATA ERROR"
		_show_endings_found()
		_show_menu_buttons()
		return

	ending_title.text = StoryData.ENDING_TITLES[ending_key]
	_record_ending(ending_key)
	_show_endings_found()

	if GameState.story_flags.get("late_closure", false):
		await Dialogue.show_lines(StoryData.LINES["late_closure"])
	await Dialogue.show_lines(StoryData.ENDINGS[ending_key])
	var epilogue := _epilogue_for_visits()
	if epilogue != "" and ending_key != "unspoken" and ending_key != "stuck":
		await Dialogue.show_lines([{"who": "Narration", "text": epilogue}])
	if ending_key != "unspoken":
		await Dialogue.show_lines(StoryData.LINES["final_question"])
	_show_menu_buttons()

## The way you talked to her most often colours how the memory is remembered.
func _epilogue_for_visits() -> String:
	var counts: Dictionary = GameState.story_flags.get("approach_counts", {})
	var best := ""
	var best_count := 0
	for key in StoryData.APPROACH_ORDER:
		var count := int(counts.get(key, 0))
		if count > best_count:
			best = key
			best_count = count
	return StoryData.EPILOGUES.get(best, "")

func _record_ending(ending_key: String) -> void:
	var config := ConfigFile.new()
	var load_error := config.load(ENDINGS_FILE)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not load ending progress '%s': %s." % [ENDINGS_FILE, error_string(load_error)])
		return

	var seen_endings := PackedStringArray()
	var stored: Variant = config.get_value("progress", "seen", PackedStringArray())
	if stored is PackedStringArray:
		seen_endings = stored
	elif stored is Array:
		for value in stored:
			seen_endings.append(str(value))
	elif stored != null:
		push_error("Ending progress in '%s' has an invalid format." % ENDINGS_FILE)
		return

	if not seen_endings.has(ending_key):
		seen_endings.append(ending_key)
	config.set_value("progress", "seen", seen_endings)
	var save_error := config.save(ENDINGS_FILE)
	if save_error != OK:
		push_error("Could not save ending progress '%s': %s." % [ENDINGS_FILE, error_string(save_error)])

func _show_endings_found() -> void:
	var config := ConfigFile.new()
	var load_error := config.load(ENDINGS_FILE)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not read ending progress '%s': %s." % [ENDINGS_FILE, error_string(load_error)])
		endings_found.text = "Endings found: ?/%d" % TOTAL_ENDINGS
		return
	var seen: Variant = config.get_value("progress", "seen", PackedStringArray())
	var count := 0
	if seen is PackedStringArray or seen is Array:
		count = seen.size()
	endings_found.text = "Endings found: %d/%d" % [count, TOTAL_ENDINGS]

func _show_menu_buttons() -> void:
	play_again.show()
	quit_button.show()

func _play_again() -> void:
	GameState.reset()
	await Fader.change_scene("res://intro_cutscene.tscn")

func _quit() -> void:
	get_tree().quit()
