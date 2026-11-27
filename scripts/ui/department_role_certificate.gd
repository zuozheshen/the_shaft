extends Control
## 卡面使用场景设计比例，在文书剩余阅读区内等比适配。

@onready var _face: Panel = $CardFace
@onready var _design_size: Vector2 = _face.size


func _ready() -> void:
	resized.connect(_fit_face)
	_fit_face()


func render(document: Dictionary, add_field: Callable) -> void:
	_face.get_node("CardTitle").text = document.title
	_face.get_node("Issuer").text = document.source.source_id
	# 现有标志属于后勤部门。机电岗位证仅显示其签发部门及原生字段。
	_face.get_node("DepartmentMark").visible = document.material_type != "maintenance_role_certificate"
	var identity := _face.get_node("IdentityFields") as VBoxContainer
	var surface: Color = _face.get_theme_stylebox("panel").bg_color
	for field_id in ["person_number", "role", "qualification"]:
		var label := add_field.call(identity, document.fields[field_id], surface) as Label
		label.add_theme_font_size_override("font_size", 37 if field_id == "person_number" else 23)
	var endorsement := add_field.call(_face.get_node("Endorsement"), document.fields.endorsement, surface) as Label
	endorsement.add_theme_font_size_override("font_size", 22)
	var number := add_field.call(_face.get_node("DepartmentNumber"), document.fields.department_job_number, surface) as Label
	number.add_theme_font_size_override("font_size", 17)


func get_aspect_ratio() -> float:
	return _design_size.aspect()


func _fit_face() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	var fit := minf(size.x / _design_size.x, size.y / _design_size.y)
	_face.scale = Vector2(fit, fit)
	_face.position = (size - _design_size * fit) * 0.5
