extends RefCounted
## 正文版式只读取取得时的快照。可引用字段由窗口用同一入口创建。

const Style := preload("res://scripts/ui/terminal_ui_style.gd")
const FieldControl := preload("res://scripts/ui/document_field_control.gd")
const RoleCard := preload("res://scenes/ui/documents/department_role_certificate.tscn")
const TransferOrder := preload("res://scripts/ui/transfer_work_order.gd")
const CARD_FIELDS := ["person_number", "role", "qualification", "endorsement", "department_job_number"]
const ORDER_FIELDS := ["destination", "person_number", "task_time", "container_count", "issued_at",
	"cold_chain_hold_minutes", "order_number", "department_job_number"]
const CHANNEL_LABELS := {"passenger": "乘客提交", "left": "左台调阅", "right": "右台调阅",
	"main": "主台摘录", "system": "系统参考"}


static func render(body: VBoxContainer, document: Dictionary, add_field: Callable) -> float:
	# 版式覆盖完整字段集合时才采用专用卡面，其他版本保留旧版可读性与引用。
	if document.material_type == "department_role_certificate" and document.fields.size() == CARD_FIELDS.size() \
			and document.fields.has_all(CARD_FIELDS):
		var card := RoleCard.instantiate()
		body.add_child(card)
		card.render(document, add_field)
		return card.get_aspect_ratio()
	# 只有带完整电子表单数据的快照使用固定版式，原版和扩展字段仍走旧阅读路径。
	if document.material_type == "transfer_work_order" and document.fields.size() == ORDER_FIELDS.size() \
			and document.fields.has_all(ORDER_FIELDS) and document.original_text.get_slice_count("\n") == 2 \
			and document.fields.destination.display_value.contains(" · ") \
			and document.fields.values().all(func(field: Dictionary) -> bool: return field.has_value):
		var order := TransferOrder.new()
		body.add_child(order)
		order.render(document, add_field)
		return order.get_aspect_ratio()
	_render_legacy(body, document, add_field)
	return 0.0


static func metadata_tooltip(receipt: Dictionary) -> String:
	var document: Dictionary = receipt.document
	var source: Dictionary = document.source
	return "%s  ·  文书 v%d  ·  来源版本 %s  |  %s" % [
		CHANNEL_LABELS.get(receipt.route, "已取得"), document.version, source.source_version, source.origin_ref]


static func _render_legacy(body: VBoxContainer, document: Dictionary, add_field: Callable) -> void:
	var kind: String = document.source.kind
	match kind:
		"system_reference":
			var prose := text_label(document.original_text)
			prose.add_theme_font_override("font", Style.font(["Noto Serif SC", "SimSun"]))
			prose.add_theme_constant_override("line_spacing", 8)
			body.add_child(prose)
		"personnel_record", "duty_record":
			_render_fields(body, document, add_field, true)
			body.add_child(HSeparator.new())
			body.add_child(text_label(document.original_text))
		"floor_archive":
			if not String(document.owner_id).is_empty():
				var number := text_label(document.owner_id)
				number.add_theme_font_override("font", Style.font(["Consolas", "Cascadia Mono"]))
				number.add_theme_font_size_override("font_size", 54)
				body.add_child(number)
			body.add_child(HSeparator.new())
			_render_fields(body, document, add_field, true)
			body.add_child(text_label(document.original_text))
		"call_excerpt":
			quote_card(body).add_child(text_label(document.original_text))
		_:
			body.add_child(text_label(document.original_text))
	if kind not in ["personnel_record", "duty_record", "floor_archive"]:
		_render_fields(body, document, add_field, false)


static func _render_fields(body: VBoxContainer, document: Dictionary, add_field: Callable, ruled: bool) -> void:
	if not document.fields.is_empty():
		body.add_child(HSeparator.new())
	for field: Dictionary in document.fields.values():
		var label := add_field.call(body, field) as Label
		# 原版分隔线只跟在未启用引用的字段后面。
		if ruled and not label.get_parent() is FieldControl:
			body.add_child(HSeparator.new())


static func quote_card(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	var rule := Style.box(Style.HOVER, Style.PICKED, 0, 14, 10)
	rule.border_width_left = 4
	panel.add_theme_stylebox_override("panel", rule)
	parent.add_child(panel)
	return panel


static func text_label(content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_color_override("font_color", Style.INK)
	label.add_theme_constant_override("line_spacing", 5)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
