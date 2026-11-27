class_name DocumentFieldControl
extends PanelContainer
## 字段显示和交互共用同一个固定版本的引用。证据槽仍由工作区维护。

const Style := preload("res://scripts/ui/terminal_ui_style.gd")
const SLOT_LABELS := ["A", "B"]
const SLOT_BADGE_SPACE := 28.0

signal reference_requested(ref: Dictionary)

var label: Label
var button: Button
var _badge: Label
var _surface_override: Color
var _paper: Color
var _ink: Color
var _located := false


func configure(field_label: Label, ref: Dictionary, surface := Color.TRANSPARENT) -> void:
	label = field_label
	_surface_override = surface
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.box(Color.TRANSPARENT, Style.EDGE, 0, 9, 6))
	button = Button.new()
	button.set_meta("review_ref", ref)
	button.tooltip_text = "引用为证据"
	if _surface_override.a > 0.0:
		# 固定版式可能缩写显示，提示保留完整值。自适应正文可直接阅读。
		button.tooltip_text += "\n" + label.text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(reference_requested.emit.bind(ref))
	var clear := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, clear)
	add_child(button)

	var text_space := StyleBoxEmpty.new()
	text_space.content_margin_right = SLOT_BADGE_SPACE
	label.add_theme_stylebox_override("normal", text_space)
	add_child(label)
	_badge = Label.new()
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_badge.hide()
	add_child(_badge)
	# 现有预览和回归仍可在字段行上查到按钮及角标。
	set_meta("review_button", button)
	set_meta("slot_badge", _badge)
	button.mouse_entered.connect(queue_redraw)
	button.mouse_exited.connect(queue_redraw)
	label.resized.connect(queue_redraw)


func set_feedback(paper: Color, slot: int, located: bool) -> void:
	_paper = _surface_override if _surface_override.a > 0.0 else paper
	_ink = _paper.lerp(Color.WHITE if _paper.get_luminance() < 0.26 else Color.BLACK, 0.82)
	_located = located
	label.add_theme_color_override("font_color", _ink)
	button.add_theme_stylebox_override("focus", Style.box(Color.TRANSPARENT, _ink, 2, 0, 0))
	_badge.visible = slot >= 0
	if _badge.visible:
		_badge.text = SLOT_LABELS[slot]
		_badge.add_theme_font_size_override("font_size", maxi(10, roundi(label.get_theme_default_font_size() * 0.75)))
		_badge.add_theme_color_override("font_color", _ink)
		_badge.add_theme_stylebox_override("normal", Style.box(Color(_ink, 0.09), Color(_ink, 0.5), 1, 4, 1))
	queue_redraw()


func _draw() -> void:
	if button.is_hovered() or _located:
		var width := maxf(0.0, label.size.x - SLOT_BADGE_SPACE)
		var fill := Color(_ink, 0.12)
		if label.get_line_count() <= 1:
			var font := label.get_theme_font("font")
			var font_size := label.get_theme_font_size("font_size")
			var text_width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			width = minf(text_width + 8, minf(width, label.size.x * 0.72))
			fill = Color(_ink, 0.17) if _paper.get_luminance() < 0.26 else Color.WHITE.lerp(_paper, 0.14)
		draw_rect(Rect2(label.position - Vector2(3, 2), Vector2(width, label.size.y + 4)), fill)
	var mark := Vector2(label.position.x - 5, label.position.y + label.size.y * 0.5)
	if _badge.visible or _located:
		draw_line(mark - Vector2(0, 5), mark + Vector2(0, 5), _ink, 2.0, true)
	else:
		draw_circle(mark, 1.25, Color(_ink, 0.33), true)
