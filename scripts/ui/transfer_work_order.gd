extends Control
## 固定坐标属于单据本身。阅读区变化时，表单与字段热区一起等比缩放。

const Style := preload("res://scripts/ui/terminal_ui_style.gd")
const DESIGN_SIZE := Vector2(560, 512)
const FACE_COLOR := Color("#f1e4c8")
const MUTED_INK := Color("#675240")
const RULE := Color("#baaa8c")
const HEADER_RULE := Color("#876c51")

var _face: Panel


func _ready() -> void:
	name = "TransferWorkOrder"
	custom_minimum_size.y = 24
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face = Panel.new()
	_face.name = "FormFace"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_theme_stylebox_override("panel", Style.box(FACE_COLOR, Style.EDGE, 0, 0, 0))
	_face.size = DESIGN_SIZE
	add_child(_face)
	resized.connect(_fit_face)
	_fit_face()


func render(document: Dictionary, add_field: Callable) -> void:
	var fields: Dictionary = document.fields
	var sans := Style.font(["Noto Sans SC", "Microsoft YaHei UI", "Microsoft YaHei"])
	sans.font_weight = 550
	var serif := Style.font(["Noto Serif SC", "Source Han Serif SC", "SimSun"])
	serif.font_weight = 650
	var mono := Style.font(["Cascadia Mono", "Consolas", "DejaVu Sans Mono"])
	var order_number: String = fields.order_number.comparable_value
	var issue_time: String = fields.issued_at.comparable_value
	var name_text: String = fields.person_number.display_value
	var destination_text: String = fields.destination.display_value

	_caption(Vector2(28, 19), 305, document.original_text.get_slice("\n", 0), 19, sans)
	_caption(Vector2(28, 45), 335, "物资转运派工单", 31, sans, Style.INK)
	var short_number := _caption(Vector2(365, 49), 167, "NO. " + order_number.rsplit("-", false, 1)[-1], 27, mono)
	short_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line(104, 2, HEADER_RULE)

	_caption(Vector2(28, 118), 189, "目的楼层", 18, sans)
	_caption(Vector2(254, 118), 278, "作业任务", 18, sans)
	_field(Vector2(19, 135), 205, fields.destination, add_field, 78, mono, String(fields.destination.comparable_value))
	_caption(Vector2(254, 151), 278, destination_text.get_slice(" · ", 1), 41, serif, Style.INK)
	_line(236)

	_caption(Vector2(28, 247), 230, "执行人员", 18, sans)
	_caption(Vector2(290, 247), 242, "作业时段", 18, sans)
	_field(Vector2(19, 265), 239, fields.person_number, add_field, 27, sans, name_text.get_slice("：", 1))
	_field(Vector2(281, 265), 251, fields.task_time, add_field, 27, mono)
	_field(Vector2(19, 301), 239, fields.department_job_number, add_field, 17, mono,
		String(fields.department_job_number.comparable_value))
	_line(336)

	_field(Vector2(19, 345), 239, fields.container_count, add_field, 25, sans)
	_caption(Vector2(290, 351), 242, document.original_text.get_slice("\n", 1), 22, sans)
	_field(Vector2(19, 381), 513, fields.cold_chain_hold_minutes, add_field, 21, sans)
	_line(429)

	_caption(Vector2(28, 441), 230, "后勤调度签发", 17, sans)
	_caption(Vector2(290, 441), 242, "完整派工单号", 17, sans)
	_field(Vector2(19, 459), 239, fields.issued_at, add_field, 20, mono, issue_time.rsplit(" ", false, 1)[-1])
	_field(Vector2(281, 459), 251, fields.order_number, add_field, 20, mono, order_number)


func render_maintenance(document: Dictionary, add_field: Callable) -> void:
	var fields: Dictionary = document.fields
	var sans := Style.font(["Noto Sans SC", "Microsoft YaHei UI", "Microsoft YaHei"])
	var mono := Style.font(["Cascadia Mono", "Consolas", "DejaVu Sans Mono"])
	_caption(Vector2(28, 19), 504, document.source.source_id, 19, sans)
	_caption(Vector2(28, 45), 504, document.title, 27, sans, Style.INK)
	_line(104, 2, HEADER_RULE)

	_caption(Vector2(28, 118), 189, "目的楼层", 18, sans)
	_caption(Vector2(254, 118), 278, "作业任务", 18, sans)
	_field(Vector2(19, 135), 205, fields.destination, add_field, 78, mono)
	var task := _field(Vector2(245, 153), 287, fields.maintenance_task, add_field, 24, sans)
	task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line(236)

	_caption(Vector2(28, 247), 230, "执行人员", 18, sans)
	_caption(Vector2(290, 247), 242, "作业时段", 18, sans)
	_field(Vector2(19, 265), 239, fields.person_number, add_field, 27, sans)
	_field(Vector2(281, 265), 251, fields.task_time, add_field, 23, mono)
	_field(Vector2(19, 301), 239, fields.department_job_number, add_field, 17, mono)
	_line(336)

	_caption(Vector2(28, 347), 230, "签发", 18, sans)
	_caption(Vector2(290, 347), 242, "签发时间", 18, sans)
	_field(Vector2(19, 374), 239, fields.issued_by, add_field, 24, sans)
	_field(Vector2(281, 374), 251, fields.issued_at, add_field, 24, mono)
	_line(429)

	_caption(Vector2(28, 441), 230, "完整派工单号", 17, sans)
	_field(Vector2(19, 459), 239, fields.order_number, add_field, 20, mono)


func get_aspect_ratio() -> float:
	return DESIGN_SIZE.aspect()


func _fit_face() -> void:
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	if factor > 0.0:
		_face.scale = Vector2.ONE * factor
		_face.position = (size - DESIGN_SIZE * factor) * 0.5


func _line(y: float, thickness := 1.0, color := RULE) -> void:
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = color
	rule.position = Vector2(28, y)
	rule.size = Vector2(504, thickness)
	_face.add_child(rule)


func _caption(at: Vector2, width: float, text: String, points: int, font: Font, ink := MUTED_INK) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.position = at
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size.x = width
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", ink)
	_face.add_child(label)
	return label


func _field(at: Vector2, width: float, field: Dictionary, add_field: Callable,
		points: int, font: Font, short_value := "") -> Label:
	var cell := VBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.position = at
	cell.size.x = width
	_face.add_child(cell)
	# 共用控件先绑定完整快照。这里缩写的只是表面文字，悬停仍能见到原值。
	var label := add_field.call(cell, field, FACE_COLOR) as Label
	if not short_value.is_empty():
		label.text = short_value
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", points)
	return label
