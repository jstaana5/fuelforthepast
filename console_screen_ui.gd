extends Control
class_name ConsoleScreenUI

signal rules_decided(agreed: bool)
signal object_confirmed(id: String)
signal closed

var object_ids: Array[String] = []

var _rule_pages: Array[String] = []
var _rule_page := 0
var _object_index := 0

var _layout: MarginContainer
var _content: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_frame()
	_collect_rule_pages()
	show_idle()

func _build_frame() -> void:
	var background := ColorRect.new()
	background.color = Color(0.008, 0.035, 0.022, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_layout = MarginContainer.new()
	_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layout.add_theme_constant_override("margin_left", 30)
	_layout.add_theme_constant_override("margin_top", 28)
	_layout.add_theme_constant_override("margin_right", 30)
	_layout.add_theme_constant_override("margin_bottom", 28)
	add_child(_layout)

	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.012, 0.065, 0.038, 1.0)
	frame_style.border_color = Color(0.18, 0.9, 0.48, 0.85)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(10)
	frame_style.set_content_margin_all(24)
	frame.add_theme_stylebox_override("panel", frame_style)
	_layout.add_child(frame)

	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 18)
	frame.add_child(_content)

func _collect_rule_pages() -> void:
	_rule_pages.clear()
	_append_rule_lines(StoryData.LINES["rules_intro"])
	_append_rule_lines(StoryData.LINES["rules_list"])
	_append_rule_lines(StoryData.LINES["rules_prompt"])

func _append_rule_lines(lines: Array) -> void:
	for entry in lines:
		if entry is Dictionary:
			_rule_pages.append(str(entry["text"]))
		else:
			_rule_pages.append(str(entry))

func show_idle() -> void:
	_clear_content()
	_add_heading("TEMPORAL ACCESS")
	var idle_text := _make_body_label("APPROACH THE CONSOLE\n\nPress E to review the travel terms.")
	_content.add_child(idle_text)

func show_rules() -> void:
	_rule_page = 0
	_render_rules()

func show_objects() -> void:
	_render_objects()

func set_objects(ids: Array[String]) -> void:
	object_ids = ids.duplicate()
	_object_index = 0

func close_to_idle() -> void:
	show_idle()

func _render_rules() -> void:
	_clear_content()
	_add_heading("TRAVEL TERMS")

	var terms := _make_body_label(_rule_pages[_rule_page])
	terms.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(terms)

	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 14)
	_content.add_child(controls)

	if _rule_page > 0:
		controls.add_child(_make_button("←", _change_rule_page.bind(-1)))
	else:
		controls.add_child(_make_spacer())

	var page_label := Label.new()
	page_label.text = "%d / %d" % [_rule_page + 1, _rule_pages.size()]
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_label.custom_minimum_size = Vector2(120, 54)
	page_label.add_theme_font_size_override("font_size", 22)
	page_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.7))
	controls.add_child(page_label)

	if _rule_page < _rule_pages.size() - 1:
		controls.add_child(_make_button("→", _change_rule_page.bind(1)))
	else:
		var rule_choices: Array = StoryData.CHOICES["rules"]
		controls.add_child(_make_button(rule_choices[0], _decide_rules.bind(true)))
		controls.add_child(_make_button(rule_choices[1], _decide_rules.bind(false)))

func _render_objects() -> void:
	_clear_content()
	_add_heading("CHOOSE AN OBJECT")

	if object_ids.is_empty():
		_add_heading("NO OBJECTS REMAIN")
		return

	var object_id := object_ids[_object_index]
	var object_name: String = StoryData.OBJECT_NAMES[object_id]
	var title := Label.new()
	title.text = object_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.64, 1.0, 0.76))
	_content.add_child(title)

	var selection := HBoxContainer.new()
	selection.alignment = BoxContainer.ALIGNMENT_CENTER
	selection.add_theme_constant_override("separation", 18)
	_content.add_child(selection)

	selection.add_child(_make_button("←", _change_object.bind(-1)))
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(360, 250)
	image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var object_texture := load(StoryData.OBJECT_IMAGE_PATHS[object_id]) as Texture2D
	if object_texture == null:
		push_error("Could not load object illustration for '%s'." % object_id)
	else:
		image.texture = object_texture
	selection.add_child(image)
	selection.add_child(_make_button("→", _change_object.bind(1)))

	var description := ""
	for memory_line in StoryData.OBJECT_MEMORIES[object_id]:
		if not description.is_empty():
			description += "\n"
		description += str(memory_line)
	var memory_label := _make_body_label(description)
	memory_label.custom_minimum_size = Vector2(0, 100)
	_content.add_child(memory_label)

	var choices := HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation", 18)
	_content.add_child(choices)
	var object_choices: Array = StoryData.CHOICES["object_confirm"]
	choices.add_child(_make_button(object_choices[0], _confirm_object))
	choices.add_child(_make_button(object_choices[1], _cancel_object))

func _clear_content() -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()

func _add_heading(text: String) -> void:
	var heading := Label.new()
	heading.text = text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	heading.add_theme_color_override("font_color", Color(0.4, 1.0, 0.62))
	_content.add_child(heading)

func _make_body_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 25)
	label.add_theme_color_override("font_color", Color(0.78, 1.0, 0.85))
	return label

func _make_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(maxf(90.0, text.length() * 13.0), 58)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color(0.82, 1.0, 0.86))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.16, 0.085, 1.0)
	normal.border_color = Color(0.25, 0.95, 0.52, 0.8)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	button.add_theme_stylebox_override("normal", normal)
	button.pressed.connect(callback)
	return button

func _make_spacer() -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(150, 58)
	return spacer

func _change_rule_page(direction: int) -> void:
	_rule_page = clampi(_rule_page + direction, 0, _rule_pages.size() - 1)
	_render_rules()

func _change_object(direction: int) -> void:
	_object_index = posmod(_object_index + direction, object_ids.size()) if not object_ids.is_empty() else 0
	_render_objects()

func _decide_rules(agreed: bool) -> void:
	rules_decided.emit(agreed)

func _confirm_object() -> void:
	if not object_ids.is_empty():
		object_confirmed.emit(object_ids[_object_index])

func _cancel_object() -> void:
	closed.emit()
