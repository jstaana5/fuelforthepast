extends CanvasLayer

signal line_finished
signal choice_made(index: int)

const CHARS_PER_SEC := 40.0

var _panel: PanelContainer
var _speaker: Label
var _text: RichTextLabel
var _hint: Label
var _choices_box: VBoxContainer
var _choices_center: CenterContainer

var _typing := false
var _waiting_choice := false
var _line_waiting := false
var _interrupt_requested := false
var _tween: Tween
var is_open := false

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_panel.hide()
	_choices_center.hide()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 80
	_panel.offset_right = -80
	_panel.offset_top = -220
	_panel.offset_bottom = -40
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.78)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_panel)

	var vb := VBoxContainer.new()
	_panel.add_child(vb)

	_speaker = Label.new()
	_speaker.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	vb.add_child(_speaker)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(0, 80)
	_text.add_theme_font_size_override("normal_font_size", 22)
	vb.add_child(_text)

	_hint = Label.new()
	_hint.text = "Click or press Space  ▶"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.modulate = Color(1, 1, 1, 0.6)
	vb.add_child(_hint)

	_choices_center = CenterContainer.new()
	_choices_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choices_center.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(_choices_center)

	var choices_panel := PanelContainer.new()
	choices_panel.custom_minimum_size = Vector2(720, 0)
	var choices_style := StyleBoxFlat.new()
	choices_style.bg_color = Color(0.015, 0.025, 0.04, 0.9)
	choices_style.set_corner_radius_all(12)
	choices_style.set_content_margin_all(18)
	choices_panel.add_theme_stylebox_override("panel", choices_style)
	_choices_center.add_child(choices_panel)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 12)
	choices_panel.add_child(_choices_box)
	_choices_center.hide()

func _set_player_mouse_free(free: bool) -> void:
	for p in get_tree().get_nodes_in_group("player"):
		if p.has_method("set_mouse_free"):
			p.set_mouse_free(free)
	is_open = free

func _input(event: InputEvent) -> void:
	if not _panel.visible or _waiting_choice:
		return
	var pressed: bool = event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	else:
		line_finished.emit()

func _finish_typing() -> void:
	if _tween:
		_tween.kill()
	_text.visible_ratio = 1.0
	_typing = false
	_hint.show()

func say(speaker: String, line: String) -> void:
	if speaker == "You" and line.to_lower().contains("i love you"):
		GameState.story_flags["i_love_you_count"] = int(GameState.story_flags.get("i_love_you_count", 0)) + 1
	_panel.show()
	_choices_center.hide()
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = line
	_text.visible_ratio = 0.0
	_hint.hide()
	_typing = true
	var dur := maxf(0.3, line.length() / CHARS_PER_SEC)
	_tween = create_tween()
	_tween.tween_property(_text, "visible_ratio", 1.0, dur)
	_tween.finished.connect(func():
		_typing = false
		_hint.show())
	_line_waiting = true
	await line_finished
	_line_waiting = false

func show_lines(lines: Array, speaker: String = "") -> void:
	_interrupt_requested = false
	is_open = true
	for entry in lines:
		if _interrupt_requested:
			break
		if entry is Dictionary:
			await say(entry.get("who", speaker), entry["text"])
		else:
			await say(speaker, str(entry))
	_panel.hide()
	is_open = false

func show_choices(options: Array, prompt: String = "") -> int:
	_set_player_mouse_free(true)
	if prompt != "":
		_panel.show()
		_speaker.text = ""
		_text.text = prompt
		_text.visible_ratio = 1.0
		_hint.hide()
	else:
		_panel.hide()
	for c in _choices_box.get_children():
		c.queue_free()
	_waiting_choice = true
	_choices_box.show()
	for i in options.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(680, 64)
		b.add_theme_font_size_override("font_size", 20)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var option_text := Label.new()
		option_text.text = str(options[i])
		option_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		option_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		option_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		option_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		option_text.offset_left = 14.0
		option_text.offset_right = -14.0
		option_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(option_text)
		b.pressed.connect(func(): choice_made.emit(i))
		_choices_box.add_child(b)
	_choices_center.show()
	var picked: int = await choice_made
	_waiting_choice = false
	_choices_center.hide()
	_panel.hide()
	_set_player_mouse_free(false)
	return picked

func interrupt() -> void:
	_interrupt_requested = true
	if _typing:
		_finish_typing()
	if _line_waiting:
		line_finished.emit()
	if _waiting_choice:
		choice_made.emit(-1)

func play(key: String) -> void:
	await show_lines(StoryData.LINES[key])
