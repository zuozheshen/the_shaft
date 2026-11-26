extends RefCounted
## 两种版式共用真实 DocumentWindow；布局只移动已经绑定引用的控件。

const Style := preload("res://scripts/ui/terminal_ui_style.gd")


static func apply(window: DocumentWindow) -> bool:
	if window.body.has_node("DepartmentRoleCertificate") or window.body.has_node("TransferWorkOrder"):
		return true
	var document: Dictionary = window.receipt.document
	var material: String = document.material_type
	if material not in ["department_role_certificate", "transfer_work_order"]:
		return false

	var role := material == "department_role_certificate"
	var paper := Color("#d6e2d0") if role else Color("#fff0d1")
	var edge := Color("#59785f") if role else Color("#a78248")
	window.scroll.add_theme_stylebox_override("panel", Style.box(paper, edge, 0, 14, 12))
	var layout := VBoxContainer.new()
	layout.name = "RoleCardLayout" if role else "TransferFormLayout"
	layout.add_theme_constant_override("separation", 12)
	window.body.add_child(layout)
	window.body.move_child(layout, 1) # 历史版本仍排在正文前。
	if role:
		_role_card(window, layout, paper, edge)
	else:
		_transfer_form(window, layout)

	# 补充字段仍可阅读及引用；各版即使字段不齐也能独立展示。
	for field_id: String in window._field_labels:
		if _field_control(window, field_id).get_parent() == window.body:
			_place(window, layout, field_id)
	for child in window.body.get_children():
		if child is HSeparator:
			child.hide()
		elif child is Label and not child.text.is_empty():
			child.reparent(layout, false)
		elif child is Label:
			child.hide()
	_source_details(layout, document)
	window.focus_layout_changed.emit()
	return true


static func _role_card(window: DocumentWindow, layout: VBoxContainer, paper: Color, edge: Color) -> void:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Style.box(paper.lightened(0.20), edge, 1, 12, 12))
	layout.add_child(card)
	var identity := HBoxContainer.new()
	identity.add_theme_constant_override("separation", 12)
	card.add_child(identity)
	var portrait := PanelContainer.new()
	portrait.custom_minimum_size = Vector2(56, 76)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_theme_stylebox_override("panel", Style.box(paper.darkened(0.08), edge, 1, 4, 4))
	identity.add_child(portrait)
	var photo_label := _caption(portrait, "证件照")
	photo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var credentials := VBoxContainer.new()
	credentials.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(credentials)
	_place(window, credentials, "person_number", 1.5)
	_place(window, credentials, "role")
	_place(window, credentials, "qualification")
	_place(window, layout, "endorsement")
	_place(window, layout, "department_job_number")


static func _transfer_form(window: DocumentWindow, layout: VBoxContainer) -> void:
	_place(window, layout, "destination", 1.65)
	layout.add_child(HSeparator.new())
	_caption(layout, "执行安排")
	var cells := GridContainer.new()
	cells.name = "TaskCells"
	cells.columns = 2
	cells.add_theme_constant_override("h_separation", 14)
	layout.add_child(cells)
	for field_id in ["person_number", "task_time", "container_count", "issued_at", "cold_chain_hold_minutes", "order_number"]:
		_place(window, cells, field_id)
	_place(window, layout, "department_job_number")


static func _place(window: DocumentWindow, parent: Container, field_id: String, scale := 1.0) -> void:
	if not window._field_labels.has(field_id):
		return
	var label := window._field_labels[field_id] as Label
	var control := _field_control(window, field_id)
	control.reparent(parent, false)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scale != 1.0:
		label.add_theme_font_size_override("font_size", roundi(label.get_theme_default_font_size() * scale))


static func _field_control(window: DocumentWindow, field_id: String) -> Control:
	var label := window._field_labels[field_id] as Label
	return label.get_parent() as Control if label.get_parent().has_meta("review_button") else label


static func _source_details(layout: VBoxContainer, document: Dictionary) -> void:
	var source: Dictionary = document.source
	layout.add_child(HSeparator.new())
	_caption(layout, "人员编号：%s\n%s · 文书 v%d\n%s · 来源版本 %s" % [document.owner_id,
		source.source_id, document.version, source.origin_ref, source.source_version])


static func _caption(parent: Container, content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Style.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
