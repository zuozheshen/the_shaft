extends Node


const FLOOR_CATALOG: FloorCatalog = preload("res://data/catalogs/floor_catalog.tres")
const PASSENGER_CATALOG: PassengerCatalog = preload("res://data/catalogs/passenger_catalog.tres")
const DISPATCH_CATALOG: DispatchCatalog = preload("res://data/catalogs/dispatch_catalog.tres")
const SHIFT_CATALOG: ShiftCatalog = preload("res://data/catalogs/shift_catalog.tres")

var _floors_by_id: Dictionary = {}
var _passengers_by_id: Dictionary = {}
var _dispatches_by_id: Dictionary = {}
var _ordered_floors: Array[FloorDefinition] = []


func _ready() -> void:
	_register_floors()
	_register_passengers()
	_register_dispatches()


func _register_floors() -> void:
	_floors_by_id.clear()
	_ordered_floors.clear()

	for floor: FloorDefinition in FLOOR_CATALOG.floors:
		if floor == null:
			push_error("FloorCatalog 中存在空的楼层资源。")
			continue
		var floor_id: StringName = normalize_floor_id(String(floor.floor_id))
		if floor_id == &"":
			push_error("存在未填写 floor_id 的楼层资源。")
			continue
		if _floors_by_id.has(floor_id):
			push_error("楼层编号重复：%s" % floor_id)
			continue

		_floors_by_id[floor_id] = floor
		_ordered_floors.append(floor)

	# 顺序直接来自 Catalog，不再依赖已移除的楼层书。
	print("ContentRegistry: 已注册 %d 个楼层。" % _floors_by_id.size())


func _register_passengers() -> void:
	_passengers_by_id.clear()

	for passenger: PassengerDefinition in PASSENGER_CATALOG.passengers:
		if passenger == null:
			push_error("PassengerCatalog 中存在空的乘客资源。")
			continue
		var passenger_id: StringName = StringName(String(passenger.passenger_id).strip_edges())
		if passenger_id == &"":
			push_error("存在未填写 passenger_id 的乘客资源。")
			continue
		if _passengers_by_id.has(passenger_id):
			push_error("乘客编号重复：%s" % passenger_id)
			continue
		if passenger.display_name.strip_edges().is_empty():
			push_error("乘客 %s 未填写 display_name。" % passenger_id)
			continue

		_passengers_by_id[passenger_id] = passenger

	print("ContentRegistry: 已注册 %d 名乘客。" % _passengers_by_id.size())


func _register_dispatches() -> void:
	_dispatches_by_id.clear()

	for dispatch: DispatchDefinition in DISPATCH_CATALOG.dispatches:
		if dispatch == null:
			push_error("DispatchCatalog 中存在空的派单资源。")
			continue
		var dispatch_id: StringName = StringName(String(dispatch.dispatch_id).strip_edges())
		if dispatch_id == &"":
			push_error("存在未填写 dispatch_id 的派单资源。")
			continue
		if _dispatches_by_id.has(dispatch_id):
			push_error("派单编号重复：%s" % dispatch_id)
			continue

		var is_valid: bool = _validate_dispatch_passenger(dispatch, dispatch_id)
		is_valid = _validate_dispatch_floors(dispatch, dispatch_id) and is_valid
		if not is_valid:
			push_error("派单 %s 配置无效，未注册到 ContentRegistry。" % dispatch_id)
			continue

		_dispatches_by_id[dispatch_id] = dispatch

	print("ContentRegistry: 已注册 %d 个派单。" % _dispatches_by_id.size())


func _validate_dispatch_passenger(
		dispatch: DispatchDefinition,
		dispatch_id: StringName
) -> bool:
	var passenger_id: StringName = StringName(String(dispatch.passenger_id).strip_edges())
	if passenger_id == &"":
		push_error("派单 %s 未填写 passenger_id。" % dispatch_id)
		return false
	if not _passengers_by_id.has(passenger_id):
		push_error("派单 %s 引用了不存在的乘客：%s" % [dispatch_id, passenger_id])
		return false
	return true


func _validate_dispatch_floors(
		dispatch: DispatchDefinition,
		dispatch_id: StringName
) -> bool:
	var is_valid: bool = true
	if not has_floor(String(dispatch.pickup_floor_id)):
		push_error("派单 %s 的接乘楼层不存在：%s" % [dispatch_id, dispatch.pickup_floor_id])
		is_valid = false

	if not has_floor(String(dispatch.default_destination_floor_id)):
		push_error(
			"派单 %s 的默认目标楼层不存在：%s" % [
				dispatch_id,
				dispatch.default_destination_floor_id,
			]
		)
		is_valid = false

	var registered_floor_ids: Dictionary = {}
	for relation: DispatchFloorRelation in dispatch.floor_relations:
		if relation == null:
			push_error("派单 %s 中存在空的楼层关系。" % dispatch_id)
			is_valid = false
			continue
		var floor_id: StringName = normalize_floor_id(String(relation.floor_id))
		if floor_id == &"":
			push_error("派单 %s 中存在未填写 floor_id 的楼层关系。" % dispatch_id)
			is_valid = false
			continue
		if registered_floor_ids.has(floor_id):
			push_error("派单 %s 的楼层关系重复：%s" % [dispatch_id, floor_id])
			is_valid = false
			continue
		registered_floor_ids[floor_id] = true
		if not has_floor(String(floor_id)):
			push_error("派单 %s 关联了不存在的楼层：%s" % [dispatch_id, floor_id])
			is_valid = false
		if relation.initially_recommended and not relation.recommendation_eligible:
			push_error("派单 %s 的初始推荐楼层不具备推荐资格：%s" % [dispatch_id, floor_id])
			is_valid = false

	return is_valid


func normalize_floor_id(raw_value: String) -> StringName:
	# 只清理首尾空格，绝不转换成整数，确保 001 保持为 001。
	return StringName(raw_value.strip_edges())


func has_floor(raw_value: String) -> bool:
	return _floors_by_id.has(normalize_floor_id(raw_value))


func get_floor(raw_value: String) -> FloorDefinition:
	var floor_id: StringName = normalize_floor_id(raw_value)
	return _floors_by_id.get(floor_id) as FloorDefinition


func get_all_floors() -> Array[FloorDefinition]:
	return _ordered_floors.duplicate()


func get_all_floor_definitions() -> Array[FloorDefinition]:
	return FLOOR_CATALOG.floors.duplicate()


func get_all_passenger_definitions() -> Array[PassengerDefinition]:
	return PASSENGER_CATALOG.passengers.duplicate()


func get_all_dispatch_definitions() -> Array[DispatchDefinition]:
	return DISPATCH_CATALOG.dispatches.duplicate()


func get_all_shift_definitions() -> Array[ShiftDefinition]:
	return SHIFT_CATALOG.shifts.duplicate()


func validate_all_content() -> ContentValidationReport:
	# 完整校验按需执行，并直接读取 Catalog 原始数组以保留 null 和重复项。
	return ContentValidator.validate_content(
		get_all_floor_definitions(),
		get_all_passenger_definitions(),
		get_all_dispatch_definitions(),
		get_all_shift_definitions()
	)


func get_passenger(raw_value: String) -> PassengerDefinition:
	var passenger_id: StringName = StringName(raw_value.strip_edges())
	return _passengers_by_id.get(passenger_id) as PassengerDefinition


func get_dispatch(raw_value: String) -> DispatchDefinition:
	var dispatch_id: StringName = StringName(raw_value.strip_edges())
	return _dispatches_by_id.get(dispatch_id) as DispatchDefinition


func get_dispatch_floor_relation(
		dispatch_id: String,
		floor_id: String
) -> DispatchFloorRelation:
	var dispatch: DispatchDefinition = get_dispatch(dispatch_id)
	if dispatch == null:
		return null
	return dispatch.get_floor_relation(floor_id)


## 内容层只解析定义，不授予玩家取得权限。registry/ 前缀保留给现有身份资料视图。
func get_document_definition(dispatch_id: String, ref: Dictionary) -> DocumentDefinition:
	if not DispatchDocumentState.valid_ref(ref):
		return null
	var dispatch: DispatchDefinition = get_dispatch(dispatch_id)
	if dispatch == null:
		return null
	var found: DocumentDefinition
	for document: DocumentDefinition in dispatch.documents:
		if document != null and not String(document.document_id).begins_with("registry/") and String(document.document_id) == String(ref.document_id) and document.version == ref.version:
			if found != null:
				return null
			found = document
	if found != null:
		return found
	if ref.version != 1:
		return null
	var id: String = String(ref.document_id)
	if id.begins_with("registry/passenger/"):
		var passenger: PassengerDefinition = get_passenger(id.trim_prefix("registry/passenger/"))
		if passenger == null:
			return null
		var document: DocumentDefinition = _identity_document(id, &"passenger", passenger.passenger_id, &"personnel_record")
		document.title = passenger.display_name
		document.original_text = passenger.archive_text
		document.fields = [_identity_field(&"system_name", &"passenger", passenger.passenger_id, passenger.system_name),
			_identity_field(&"display_name", &"passenger", passenger.passenger_id, passenger.display_name)]
		return document
	if id.begins_with("registry/floor/"):
		return _floor_identity_document(get_floor(id.trim_prefix("registry/floor/")))
	return null


func _floor_identity_document(definition: FloorDefinition) -> DocumentDefinition:
	if definition == null:
		return null
	var id := "registry/floor/%s" % definition.floor_id
	var document := _identity_document(id, &"floor", definition.floor_id, &"floor_archive")
	document.title = definition.display_name
	var field := _identity_field(&"floor_id", &"floor", definition.floor_id, String(definition.floor_id))
	field.value_type = "floor_id"
	document.fields = [field, _identity_field(&"display_name", &"floor", definition.floor_id, definition.display_name)]
	# 只保存已登记字段，旧楼层的身份档案仍可按原版本取得。
	var archive_fields := {
		&"current_function": definition.current_function,
		&"current_area": definition.current_area,
		&"administrative_access_conditions": definition.administrative_access_conditions,
		&"current_status_note": definition.current_status_note,
		&"elevator_block_reason": definition.elevator_block_reason,
		&"former_name": definition.former_name,
	}
	for id_field: StringName in archive_fields:
		var value: String = archive_fields[id_field]
		if not value.is_empty():
			document.fields.append(_identity_field(id_field, &"floor", definition.floor_id, value))
	if not definition.development_background.is_empty():
		document.original_text = "历史与开发背景\n%s" % definition.development_background
	return document


## 只读查询。归属和来源匹配时取唯一档案的最新版本。
func query_floor_archive(floor_id: String, dispatch: DispatchDefinition) -> Dictionary:
	var definition := get_floor(floor_id)
	if definition == null:
		for candidate: FloorDefinition in _ordered_floors:
			if String(candidate.floor_id).begins_with(floor_id):
				return {"status": "prefix"}
		return {"status": "unknown"}

	var archive: DocumentDefinition = null
	if dispatch != null:
		for document: DocumentDefinition in dispatch.documents:
			if document == null or document.source == null or document.source.kind != &"floor_archive" \
					or document.owner_type != &"floor" or document.owner_id != definition.floor_id:
				continue
			if archive != null and archive.document_id != document.document_id:
				return {"status": "ambiguous"}
			if archive == null or document.version > archive.version:
				archive = document
	if archive == null:
		archive = _floor_identity_document(definition)
	elif String(archive.document_id).begins_with("registry/") \
			or get_document_definition(String(dispatch.dispatch_id),
				{"document_id": String(archive.document_id), "version": archive.version}) != archive \
			or validate_document_definitions([archive]).has_errors():
		return {"status": "invalid"}
	return {"status": "found", "document": archive.snapshot(),
		"elevator_accessible": definition.elevator_accessible,
		"elevator_block_reason": definition.elevator_block_reason}


## 左台只查派单绑定的人员，保留定义顺序，并为每份文件取最新版本。
func get_current_passenger_archive_documents(dispatch: DispatchDefinition) -> Array[DocumentDefinition]:
	var records: Array[DocumentDefinition] = []
	if dispatch == null or get_passenger(String(dispatch.passenger_id)) == null:
		return records
	var latest: Dictionary = {}
	for document: DocumentDefinition in dispatch.documents:
		if document == null or document.source == null or document.owner_type != &"passenger" \
				or document.owner_id != dispatch.passenger_id \
				or document.source.kind not in [&"personnel_record", &"duty_record"] \
				or String(document.document_id).begins_with("registry/"):
			continue
		if not latest.has(document.document_id) or document.version > latest[document.document_id].version:
			latest[document.document_id] = document

	for kind: StringName in [&"personnel_record", &"duty_record"]:
		if kind == &"duty_record" and records.is_empty():
			var identity := get_document_definition(String(dispatch.dispatch_id), {
				"document_id": "registry/passenger/%s" % dispatch.passenger_id, "version": 1})
			if identity != null:
				records.append(identity)
		for document: DocumentDefinition in latest.values():
			if document.source.kind == kind:
				records.append(document)
	return records


func get_system_reference_documents(dispatch_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dispatch: DispatchDefinition = get_dispatch(dispatch_id)
	if dispatch == null:
		return result
	for document: DocumentDefinition in dispatch.documents:
		if document != null and document.source != null and document.source.kind == &"system_reference":
			result.append({"document_id": String(document.document_id), "version": document.version, "title": document.title})
	return result


func validate_document_definitions(documents: Array) -> ContentValidationReport:
	var report := ContentValidationReport.new()
	ContentValidator.validate_documents(documents, report, "registry", {
		"floor": _floors_by_id, "passenger": _passengers_by_id, "dispatch": _dispatches_by_id})
	return report


func _identity_document(id: String, kind: StringName, owner: StringName, source_kind: StringName) -> DocumentDefinition:
	var document := DocumentDefinition.new()
	document.document_id = StringName(id)
	document.owner_type = kind
	document.owner_id = owner
	document.material_type = source_kind
	document.source = DocumentSourceDefinition.new()
	document.source.source_id = StringName(id)
	document.source.kind = source_kind
	var resource: Resource = get_passenger(String(owner)) if kind == &"passenger" else get_floor(String(owner))
	document.source.origin_ref = resource.resource_path if not resource.resource_path.is_empty() else "ContentRegistry:" + id
	document.source.source_version = "legacy-unversioned"
	return document


func _identity_field(id: StringName, kind: StringName, owner: StringName, value: String) -> DocumentFieldDefinition:
	var field := DocumentFieldDefinition.new()
	field.field_id = id
	field.subject_type = kind
	field.subject_id = owner
	field.comparison_key = id
	field.display_value = value
	field.comparable_value = [value]
	return field
