extends RefCounted
## 在测试实例定稿后调整正文。所有字段行仍由 DocumentWindow 创建和引用。

const Docs := preload("res://tests/fixtures/runtime/test_content_baseline_documents.gd")
const Style := preload("res://scripts/ui/terminal_ui_style.gd")


static func apply(window: DocumentWindow) -> void:
	if window.body.has_node("DepartmentRoleCertificate") or window.body.has_node("TransferWorkOrder"):
		return
	var document: Dictionary = window.receipt.document
	var paper: Color
	var ink: Color
	var edge: Color
	var hero := "destination"
	var first_detail := "order_number"
	match String(document.document_id):
		Docs.ROLE:
			paper = Color("#c0cfbc")
			ink = Color("#203e34")
			edge = Color("#526d5b")
			hero = "person_number"
			first_detail = "department_job_number"
		Docs.ORDER_DOC:
			paper = Color("#fff0d1")
			ink = Color("#493521")
			edge = Color("#a78248")
		Docs.DUTY:
			paper = Color("#19302e")
			ink = Color("#cbe9da")
			edge = Color("#6d9986")
			first_detail = "person_number"
		_:
			return

	window.add_theme_stylebox_override("panel", Style.box(paper, edge, 2, 2, 2))
	var lining := Style.box(paper, edge, 0, 16, 12)
	lining.border_width_left = 5
	window.scroll.add_theme_stylebox_override("panel", lining)
	window.title_label.tooltip_text = document.title
	window.body.add_theme_constant_override("separation", 8)
	for child in window.body.get_children():
		if child is HSeparator:
			child.hide()
		elif child is Label:
			child.add_theme_color_override("font_color", ink)
			child.visible = not child.text.is_empty()
	var hero_label := window._field_labels[hero] as Label
	hero_label.add_theme_font_size_override("font_size", roundi(hero_label.get_theme_default_font_size() * 1.55))

	if document.document_id == Docs.ROLE:
		_frame_role_card(window, edge)
	else:
		var time_label := window._field_labels.task_time as Label
		time_label.add_theme_font_size_override("font_size", roundi(time_label.get_theme_default_font_size() * 1.2))
	if document.document_id == Docs.DUTY:
		_add_heading(window, "排班台账", ink, "updated_at")
		_add_heading(window, "总仓出库台账", ink, "warehouse_release")
	_add_heading(window, "编号与来源", ink, first_detail)
	if document.document_id in [Docs.ROLE, Docs.ORDER_DOC]:
		_add_text(window, "人员编号：" + String(document.fields.person_number.comparable_value), ink)
	var source: Dictionary = document.source
	var source_text := "%s · 文书 v%d\n原始出处：%s · 来源版本 %s" % [source.source_id,
		document.version, source.origin_ref, source.source_version]
	_add_text(window, source_text, ink)
	if document.document_id == Docs.DUTY:
		var warehouse: Dictionary = document.fields.warehouse_release
		_add_text(window, "%s · 来源版本 %s\n%s" % [warehouse.source.origin_ref,
			warehouse.source.source_version, warehouse.source_note], ink)


static func _frame_role_card(window: DocumentWindow, edge: Color) -> void:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Style.box(Color("#dce7d7"), edge, 1, 8, 10))
	window.body.add_child(card)
	window.body.move_child(card, 1)
	var entries := VBoxContainer.new()
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(entries)
	for child in window.body.get_children():
		if child is Label and child.visible:
			child.reparent(entries, false)
	for id in ["person_number", "role", "qualification", "endorsement"]:
		var row := (window._field_labels[id] as Label).get_parent()
		row.reparent(entries, false)


static func _add_heading(window: DocumentWindow, title: String, ink: Color, before_field: String) -> void:
	var row := (window._field_labels[before_field] as Label).get_parent()
	var heading := _add_text(window, title, ink)
	window.body.move_child(heading, row.get_index())


static func _add_text(window: DocumentWindow, value: String, ink: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = value
	label.add_theme_color_override("font_color", ink)
	window.body.add_child(label)
	return label
