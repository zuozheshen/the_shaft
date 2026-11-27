class_name DocumentWindow
extends PanelContainer
## 窗口固定到一个已取得版本；移动、滚动与焦点均为本单 UI 状态。
const STYLE := preload("res://scripts/ui/terminal_ui_style.gd")
const FIELD_CONTROL := preload("res://scripts/ui/document_field_control.gd")
const BODY_RENDERER := preload("res://scripts/ui/document_body_renderer.gd")

signal closing
signal raised
signal newer_requested
signal geometry_changed
signal history_requested(ref: Dictionary)
signal focus_layout_changed
signal review_field_requested(ref: Dictionary)
signal reference_link_requested(target: String)

var review_enabled := false
var statement_blocks: Array = []
var _quote_body: TextEdit
var _quote_join: Button
var _candidate: Dictionary = {}
var _selecting_quote := false
var _selection_generation := 0
var _developer_scroll := -1
var _review_buttons: Array[Button] = []
var _reference_links: Array[LinkButton] = []
var document_ref: Dictionary = {}
var receipt: Dictionary = {}
var scroll: ScrollContainer
var title_label: Label
var version_label: Label
var update_button: Button
var _version_actions: HBoxContainer
var _title_bar: PanelContainer
var close_button: Button
var body: VBoxContainer
var _fixed_aspect: float = 0.0
var _drag_mode: int = 0
var _drag_start: Vector2
var _start_rect: Rect2
var history_button: Button
var history_list: VBoxContainer
var _history_refs: Array[Dictionary] = []
var _document_rendered: bool = false
var _field_labels: Dictionary = {}
var _located_field: Label
var _location_generation: int = 0
var _selected_fields: Dictionary = {}
var _history_reading_position: int = 0

func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(288, 168)
	add_theme_stylebox_override("panel", STYLE.box(STYLE.PAPER, STYLE.EDGE, 1, 2, 2))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	add_child(layout)
	_title_bar = PanelContainer.new()
	layout.add_child(_title_bar)
	var header := HBoxContainer.new()
	_title_bar.add_child(header)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.mouse_filter = Control.MOUSE_FILTER_STOP
	title_label.gui_input.connect(_title_input)
	header.add_child(title_label)
	version_label = Label.new()
	version_label.mouse_filter = Control.MOUSE_FILTER_STOP
	version_label.gui_input.connect(_title_input)
	header.add_child(version_label)
	close_button = _button(header, "×")
	close_button.tooltip_text = "关闭文书"
	close_button.custom_minimum_size.x = 36
	close_button.pressed.connect(func() -> void: closing.emit())
	set_active(false)
	_version_actions = HBoxContainer.new()
	_version_actions.hide()
	layout.add_child(_version_actions)
	history_button = _button(_version_actions, "历史版本")
	history_button.toggle_mode = true
	history_button.visible = false
	history_button.toggled.connect(_show_history)
	update_button = _button(_version_actions, "查看新版")
	update_button.hide()
	update_button.pressed.connect(func() -> void: newer_requested.emit())
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.gui_input.connect(_body_input)
	scroll.add_theme_stylebox_override("panel", STYLE.box(STYLE.PAPER, STYLE.EDGE, 0, 20, 9))
	scroll.theme_changed.connect(_refresh_field_styles)
	layout.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	history_list = VBoxContainer.new()
	history_list.visible = false
	body.add_child(history_list)
	# 角柄只负责局部缩放，不使用原生 OS 窗口。
	var grip_space := Control.new()
	grip_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grip_space.custom_minimum_size.y = 28
	layout.add_child(grip_space)
	var grip := Button.new()
	grip.text = "◢"
	grip.tooltip_text = "拖动调整窗口"
	grip.focus_mode = Control.FOCUS_NONE
	grip.custom_minimum_size = Vector2(30, 28)
	grip.add_theme_stylebox_override("normal", STYLE.box(STYLE.PAPER, STYLE.EDGE, 1, 3, 0))
	grip.add_theme_color_override("font_color", STYLE.INK)
	grip.size_flags_horizontal = Control.SIZE_SHRINK_END
	grip.size_flags_vertical = Control.SIZE_SHRINK_END
	grip.gui_input.connect(_grip_input.bind(grip))
	add_child(grip)
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			raised.emit())

func set_active(value: bool) -> void:
	_title_bar.add_theme_stylebox_override("panel",
			STYLE.box(STYLE.ACTIVE if value else STYLE.INACTIVE, STYLE.EDGE, 1, 9, 1))
	var color := STYLE.INK if value else STYLE.LIGHT
	title_label.add_theme_color_override("font_color", color)
	version_label.add_theme_color_override("font_color", color)


func _button(parent: Node, text: String) -> Button:
	var result := Button.new()
	result.text = text
	parent.add_child(result)
	return result

func show_document(value: Dictionary, latest: int) -> void:
	receipt = value.duplicate(true)
	var doc: Dictionary = receipt.document
	document_ref = {"document_id": doc.document_id, "version": doc.version}
	title_label.text = doc.title
	version_label.text = "旧版" if latest > int(doc.version) else ""
	version_label.visible = not version_label.text.is_empty()
	update_button.visible = latest > int(doc.version)
	_version_actions.visible = update_button.visible or history_button.visible
	if update_button.visible and not statement_blocks.is_empty():
		cancel_statement_selection()
	# 刷新版本提示不重建正文，避免无关资料更新打断阅读。
	if _document_rendered:
		return
	_document_rendered = true
	if not statement_blocks.is_empty():
		_render_statements(doc)
		return
	if doc.source.kind == "system_reference" and doc.material_type == "system_reference_index":
		_render_reference_index(doc.original_text)
		return
	_fixed_aspect = BODY_RENDERER.render(body, doc, _render_field)
	if _fixed_aspect > 0.0:
		var work_order: bool = doc.material_type == "transfer_work_order"
		var reader := Color("#49392d") if work_order else Color("#29332f")
		title_label.tooltip_text = BODY_RENDERER.metadata_tooltip(receipt)
		if work_order:
			title_label.tooltip_text += "\n来源机构：" + String(doc.source.source_id)
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", STYLE.box(reader, STYLE.EDGE, 1, 2, 2))
		scroll.add_theme_stylebox_override("panel", STYLE.box(reader, STYLE.EDGE, 0, 0, 0))
		# 标题或版本操作的高度改变后，正文仍沿用单据比例。
		(scroll.get_parent() as VBoxContainer).minimum_size_changed.connect(constrain)


func _render_reference_index(text: String) -> void:
	var link_pattern := RegEx.create_from_string("\\[([^\\]]+)\\]\\(([^)]+)\\)")
	for line: String in text.split("\n", false):
		var links := link_pattern.search_all(line)
		if links.is_empty():
			body.add_child(BODY_RENDERER.text_label(line))
			continue
		var row := HBoxContainer.new()
		body.add_child(row)
		for link in links:
			var button := LinkButton.new()
			button.text = link.get_string(1)
			button.tooltip_text = "转到完整规程 " + button.text
			button.add_theme_color_override("font_color", STYLE.PICKED)
			button.add_theme_color_override("font_hover_color", STYLE.INK)
			button.add_theme_color_override("font_focus_color", STYLE.INK)
			button.pressed.connect(reference_link_requested.emit.bind(link.get_string(2)))
			button.focus_entered.connect(func() -> void: scroll.ensure_control_visible(row))
			row.add_child(button)
			_reference_links.append(button)
		var summary := BODY_RENDERER.text_label(line.substr(links.back().get_end()))
		summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(summary)


func locate_reference_section(section: String) -> void:
	# 新开的文书先完成布局，已有窗口沿用当前尺寸计算条款位置。
	await get_tree().process_frame
	for block: Control in body.get_children():
		if block.get_meta("regulation_section", "") == section:
			scroll.scroll_vertical = roundi(block.position.y)
			return


func _render_field(parent: Control, field: Dictionary, surface := Color.TRANSPARENT) -> Label:
	var label := BODY_RENDERER.text_label(field.display_value)
	var field_id: String = field.field_id
	_field_labels[field_id] = label
	if review_enabled and field.has_value:
		var row := FIELD_CONTROL.new()
		row.configure(label, document_ref.merged({"field_id": field_id}), surface)
		parent.add_child(row)
		row.reference_requested.connect(review_field_requested.emit)
		row.button.focus_entered.connect(func() -> void: scroll.ensure_control_visible(row))
		_review_buttons.append(row.button)
		_refresh_field_style(field_id)
	else:
		parent.add_child(label)
	return label


func focus_controls() -> Array[Control]:
	var result: Array[Control] = [close_button]
	if update_button.visible:
		result.append(update_button)
	if history_button.visible:
		result.append(history_button)
	if history_list.visible:
		for button in history_list.get_children():
			if button is Button and not button.disabled:
				result.append(button)
	result.append(scroll)
	if _quote_body != null:
		result.append(_quote_body)
		if _quote_join.visible:
			result.append(_quote_join)
	for button in _review_buttons:
		result.append(button)
	for link in _reference_links:
		result.append(link)
	return result

func scroll_by(amount: int) -> void:
	scroll.scroll_vertical += amount

func _body_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		raised.emit()
	if not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_UP: scroll_by(-48)
		KEY_DOWN: scroll_by(48)
		KEY_PAGEUP: scroll_by(-int(scroll.size.y * 0.8))
		KEY_PAGEDOWN: scroll_by(int(scroll.size.y * 0.8))
		KEY_HOME: scroll.scroll_vertical = 0
		KEY_END: scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		_: return
	accept_event() # 到达边缘也不把滚动传给其他窗口或背景。

func _title_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(1)
		else:
			_drag_mode = 0
		accept_event()

func _grip_input(event: InputEvent, grip: Button) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_drag(2)
			if _fixed_aspect > 0.0:
				# 角柄按下和后续移动都用同一个视口坐标系。
				_drag_start = grip.get_global_transform_with_canvas() * event.position
		else:
			_drag_mode = 0
		accept_event()

func _begin_drag(mode: int) -> void:
	cancel_statement_selection()
	_drag_mode = mode
	_drag_start = get_global_mouse_position()
	_start_rect = Rect2(position, size)
	raised.emit()

func cancel_drag() -> void:
	_drag_mode = 0

func _input(event: InputEvent) -> void:
	if _drag_mode == 0:
		return
	if event is InputEventMouseButton and not event.pressed:
		_drag_mode = 0
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var change: Vector2 = event.position - _drag_start
		if _drag_mode == 1:
			position = _start_rect.position + change
		else:
			if _fixed_aspect > 0.0:
				change = change.project(Vector2(_fixed_aspect, 1.0))
			size = (_start_rect.size + change).max(custom_minimum_size)
		constrain()
		geometry_changed.emit()
		get_viewport().set_input_as_handled()

func constrain() -> void:
	var area := (get_parent() as Control).size
	if area.x <= 0 or area.y <= 0:
		return
	var bounds := size.min(area)
	if _fixed_aspect > 0.0:
		var chrome := get_theme_stylebox("panel").get_minimum_size() + scroll.get_theme_stylebox("panel").get_minimum_size()
		var layout := scroll.get_parent() as VBoxContainer
		chrome.y += layout.get_minimum_size().y - scroll.get_combined_minimum_size().y
		# 让阅读区等比缩放，标题和缩放角柄保持自己的高度。
		var available := bounds - chrome
		var minimum := get_combined_minimum_size() - chrome
		var height := maxf(minf(available.x / _fixed_aspect, available.y), maxf(minimum.x / _fixed_aspect, minimum.y))
		bounds = chrome + Vector2(_fixed_aspect, 1.0) * height
	size = bounds
	position = position.clamp(Vector2.ZERO, (area - size).max(Vector2.ZERO))

func set_history(refs: Array[Dictionary]) -> void:
	if refs == _history_refs:
		return
	var focused := get_viewport().gui_get_focus_owner()
	var lost_focus := focused != null and (history_list.is_ancestor_of(focused) or focused == history_button)
	_history_refs = refs.duplicate(true)
	for child in history_list.get_children():
		history_list.remove_child(child)
		child.queue_free()
	history_button.visible = not refs.is_empty()
	_version_actions.visible = update_button.visible or history_button.visible
	history_button.text = "历史版本 (%d)" % refs.size()
	if refs.is_empty():
		history_button.set_pressed_no_signal(false)
		history_list.visible = false
	for ref: Dictionary in refs:
		var current: bool = ref == document_ref
		var button := _button(history_list, "v%d%s" % [ref.version, " / 当前阅读" if current else ""])
		button.disabled = current
		button.set_meta("document_ref", ref.duplicate())
		button.pressed.connect(func() -> void: history_requested.emit(ref.duplicate()))
	if lost_focus:
		if history_button.visible:
			history_button.grab_focus()
		else:
			scroll.grab_focus()
	focus_layout_changed.emit()

func _show_history(value: bool) -> void:
	# 历史展开时滚到入口，收折后回到之前的正文位置，不丢阅读进度。
	var focused := get_viewport().gui_get_focus_owner()
	if not value and focused != null and history_list.is_ancestor_of(focused):
		history_button.grab_focus()
	if value and not history_list.visible:
		_history_reading_position = scroll.scroll_vertical
	history_list.visible = value and history_button.visible
	scroll.set_deferred("scroll_vertical", 0 if history_list.visible else _history_reading_position)
	focus_layout_changed.emit()

func get_reading_position() -> int:
	return _history_reading_position if history_list.visible else scroll.scroll_vertical

func restore_reading_position(value: int) -> void:
	_history_reading_position = value
	scroll.set_deferred("scroll_vertical", 0 if history_list.visible else value)


# 一个只读正文控件保留跨行选区，鼠标和手柄使用相同的字符范围。
func _render_statements(doc: Dictionary) -> void:
	_quote_body = TextEdit.new()
	_quote_body.text = doc.original_text
	_quote_body.editable = false
	_quote_body.caret_multiple = false
	_quote_body.caret_draw_when_editable_disabled = true
	_quote_body.context_menu_enabled = false
	_quote_body.drag_and_drop_selection_enabled = false
	_quote_body.deselect_on_focus_loss_enabled = false
	_quote_body.virtual_keyboard_enabled = false
	_quote_body.tab_input_mode = false
	_quote_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_quote_body.scroll_fit_content_height = true
	_quote_body.highlight_current_line = true
	var background := StyleBoxEmpty.new()
	_quote_body.add_theme_stylebox_override("normal", background)
	_quote_body.add_theme_stylebox_override("read_only", background)
	_quote_body.add_theme_color_override("font_readonly_color", STYLE.INK)
	_quote_body.add_theme_color_override("current_line_color", Color("#ccad7c"))
	_quote_body.gui_input.connect(_quote_input)
	BODY_RENDERER.quote_card(body).add_child(_quote_body)
	_quote_join = _button(scroll.get_parent(), "加入比对")
	_quote_join.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_quote_join.hide()
	_quote_join.pressed.connect(_join_statement)
	scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void:
		if _selecting_quote:
			cancel_statement_selection())
	resized.connect(_cancel_selection_if_reading)
	get_window().focus_exited.connect(_cancel_selection_if_reading)

func _quote_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() and event.is_action("ui_accept"):
		confirm_statement(_quote_body)
		accept_event()
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		cancel_statement_selection()
		_selecting_quote = true
		raised.emit()
	elif _selecting_quote:
		_selecting_quote = false
		var inside := Rect2(Vector2.ZERO, _quote_body.size).has_point(event.position) \
				and scroll.get_global_rect().has_point(_quote_body.get_global_transform() * event.position)
		_finish_quote_drag.call_deferred(_selection_generation, inside)

func _finish_quote_drag(generation: int, inside: bool) -> void:
	if generation != _selection_generation or not is_visible_in_tree():
		return
	if inside:
		_read_quote_selection()
	else:
		_quote_body.deselect()

func _read_quote_selection() -> bool:
	if update_button.visible or not _quote_body.has_selection():
		return false
	var quote := _quote_body.get_selected_text()
	if quote.strip_edges().is_empty():
		return false
	var from_line := _quote_body.get_selection_from_line()
	var start := _quote_body.get_selection_from_column()
	for line in from_line:
		start += _quote_body.get_line(line).length() + 1
	var end := start + quote.length()
	_candidate = document_ref.merged({"start": start, "end": end, "quote": quote})
	for block: Dictionary in statement_blocks:
		if start == block.start and end == block.end and quote == block.quote:
			var field: Dictionary = receipt.document.fields.get(block.field_id, {})
			if field.get("has_value", false):
				_candidate["field_id"] = block.field_id
			break
	_quote_join.show()
	focus_layout_changed.emit()
	return true

func confirm_statement(focused: Control) -> bool:
	if _quote_body == null or focused != _quote_body:
		return false
	# 键盘可先用 Shift 选字。手柄未选择时，确认当前段落。
	if not _quote_body.has_selection():
		var line := _quote_body.get_caret_line()
		_quote_body.select(line, 0, line, _quote_body.get_line(line).length())
	if _read_quote_selection():
		_quote_join.grab_focus()
	return true

func move_quote_focus(focused: Control, direction: int) -> bool:
	if _quote_body == null or focused != _quote_body:
		return false
	var line := _quote_body.get_caret_line() + direction
	if line < 0 or line >= _quote_body.get_line_count():
		return false
	cancel_statement_selection()
	_quote_body.set_caret_line(line)
	_quote_body.set_caret_column(0)
	_reveal_quote_line(line)
	return true

func _reveal_quote_line(line: int) -> void:
	var row := _quote_body.get_rect_at_line_column(line, 0)
	var y := (_quote_body.get_global_transform() * Vector2(row.position)).y - scroll.get_global_rect().position.y
	if y < 0:
		scroll_by(floori(y))
	elif y + row.size.y > scroll.size.y:
		scroll_by(ceili(y + row.size.y - scroll.size.y))

func _join_statement() -> void:
	# 确认时读取当前高亮，避免键盘调整后仍加入上一次范围。
	if _candidate.is_empty():
		return
	if not _read_quote_selection():
		cancel_statement_selection(true)
		return
	var ref := _candidate.duplicate()
	cancel_statement_selection(true)
	review_field_requested.emit(ref)

## 定位使用字段 ID，避免正文中有两个同值字段时跳错位置。
func locate_field(field_id: String) -> bool:
	var label := _field_labels.get(field_id) as Label
	if label == null:
		return false
	var previous := _located_field
	_located_field = label
	_location_generation += 1
	var generation := _location_generation
	for id: String in _field_labels:
		if _field_labels[id] == previous or _field_labels[id] == label:
			_refresh_field_style(id)
	scroll.grab_focus()
	var target := label
	if label.get_parent().has_meta("review_button"):
		scroll.ensure_control_visible(label.get_parent())
	else:
		scroll.ensure_control_visible(target)
	_clear_location_later(generation, field_id)
	return true


func _clear_location_later(generation: int, field_id: String) -> void:
	await get_tree().create_timer(1.5).timeout
	if generation != _location_generation:
		return
	_located_field = null
	_refresh_field_style(field_id)


func locate_statement(start: int, end: int) -> void:
	if _quote_body == null:
		return
	cancel_statement_selection()
	var first := _quote_position(start)
	var last := _quote_position(end)
	_quote_body.set_caret_line(first.y)
	_quote_body.set_caret_column(first.x)
	_quote_body.select(first.y, first.x, last.y, last.x)
	_quote_body.grab_focus()
	_reveal_quote_line(first.y)
	var generation := _selection_generation
	await get_tree().create_timer(1.5).timeout
	if generation == _selection_generation and _candidate.is_empty() and _quote_body.has_selection() \
			and _quote_body.get_selection_from_line() == first.y \
			and _quote_body.get_selection_from_column() == first.x \
			and _quote_body.get_selection_to_line() == last.y \
			and _quote_body.get_selection_to_column() == last.x:
		_quote_body.deselect()

func _quote_position(offset: int) -> Vector2i:
	for line in _quote_body.get_line_count():
		var length := _quote_body.get_line(line).length()
		if offset <= length:
			return Vector2i(offset, line)
		offset -= length + 1
	return Vector2i.ZERO

func _cancel_selection_if_reading() -> void:
	if _developer_scroll < 0:
		cancel_statement_selection()


func set_developer_suspended(value: bool) -> void:
	if value:
		if _developer_scroll < 0:
			_developer_scroll = scroll.scroll_vertical
		cancel_drag()
		cancel_statement_drag()
		# 旧的短暂定位计时不应清掉设置前的原文选区。
		_selection_generation += 1
	elif _developer_scroll >= 0:
		await get_tree().process_frame
		if is_visible_in_tree() and _developer_scroll >= 0:
			scroll.scroll_vertical = _developer_scroll
			_developer_scroll = -1


func cancel_statement_drag() -> void:
	if _selecting_quote:
		_selecting_quote = false
		_selection_generation += 1
		_quote_body.deselect()

func cancel_statement_selection(restore_focus: bool = false) -> bool:
	if _quote_body == null:
		return false
	_selection_generation += 1
	var had_selection := _selecting_quote or _quote_body.has_selection() or _quote_join.visible
	_selecting_quote = false
	_candidate.clear()
	_quote_body.deselect()
	if _quote_join.visible:
		if restore_focus or _quote_join.has_focus():
			_quote_body.grab_focus()
		_quote_join.hide()
		focus_layout_changed.emit()
	return had_selection

func set_evidence_fields(refs: Array[Dictionary]) -> void:
	_selected_fields.clear()
	for slot: int in refs.size():
		var ref := refs[slot]
		if ref.get("document_id") == document_ref.document_id and ref.get("version") == document_ref.version \
				and ref.has("field_id"):
			_selected_fields[ref.field_id] = slot
	_refresh_field_styles()


func _refresh_field_styles() -> void:
	for id: String in _field_labels:
		_refresh_field_style(id)


func _refresh_field_style(id: String) -> void:
	var label: Label = _field_labels[id]
	var row := label.get_parent() as FIELD_CONTROL
	if row != null:
		row.set_feedback(_field_surface(), _selected_fields.get(id, -1), _located_field == label)


func _field_surface() -> Color:
	# 预览和正式文书都从实际纸面样式获取配色，不按文书 ID 选颜色。
	var paper := scroll.get_theme_stylebox("panel") as StyleBoxFlat
	return paper.bg_color if paper != null else STYLE.PAPER
