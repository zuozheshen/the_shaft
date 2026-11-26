extends RefCounted
## 只改赵明远阅读预览中的三份定义；旧版预览继续使用原夹具。

const Baseline := preload("res://tests/fixtures/runtime/test_content_baseline_documents.gd")
const Docs := preload("res://tests/fixtures/runtime/test_documents.gd")
const TASK := "181 层 · 冷链补给"
const TIME := "09:00–12:00"
const CARGO := "温控箱 × 4"


static func apply(documents: Array[DocumentDefinition]) -> void:
	for document in documents:
		var fields := {}
		for field in document.fields:
			fields[field.field_id] = field
		match String(document.document_id):
			Baseline.ROLE:
				_role(document, fields)
			Baseline.ORDER_DOC:
				_order(document, fields)
			Baseline.DUTY:
				_duty(document, fields)


static func _role(document: DocumentDefinition, fields: Dictionary) -> void:
	document.original_text = "后勤部人员组"
	fields.person_number.display_value = "持证人：赵明远"
	var qualification := _field("qualification", "资质：冷链转运", "冷链转运", &"passenger", Baseline.PERSON)
	var endorsement := _field("endorsement", "有效签注：本班有效", "本班有效", &"passenger", Baseline.PERSON)
	document.fields = [fields.person_number, fields.role, qualification, endorsement, fields.department_job_number]


static func _order(document: DocumentDefinition, fields: Dictionary) -> void:
	# 电子表单的两行非引用正文分别给出调度线和补给类别。
	document.original_text = "后勤调度 · B线\n常规补给"
	fields.destination.display_value = TASK
	fields.person_number.display_value = "执行人：赵明远"
	fields.task_time.display_value = TIME
	fields.issued_at.display_value = "后勤调度签发 08:10"
	var cargo := _field("container_count", CARGO, 4, &"dispatch", Baseline.DISPATCH, "int")
	var limit := _field("cold_chain_hold_minutes", "冷链滞留上限：30 分钟", 30, &"dispatch", Baseline.DISPATCH, "int")
	document.fields = [fields.destination, fields.person_number, fields.task_time, cargo, fields.issued_at,
		limit, fields.order_number, fields.department_job_number]


static func _duty(document: DocumentDefinition, fields: Dictionary) -> void:
	document.title = "当班工作记录"
	document.original_text = "当班排班和总仓回传分别记载。"
	fields.destination.display_value = TASK
	fields.task_time.display_value = TIME
	fields.updated_at.display_value = "08:20  排班同步"
	fields.warehouse_release.display_value = "08:25  %s 出库" % CARGO
	fields.person_number.display_value = "人员编号：" + String(Baseline.PERSON)
	var release := fields.warehouse_release as DocumentFieldDefinition
	# 回传沿用出库字段引用的总仓台账，独立于当班文书的 08:20 排班来源。
	var reported := _field("warehouse_reported_at", "08:26  总仓回传", release.source.updated_at,
		&"dispatch", Baseline.DISPATCH)
	reported.source = release.source
	reported.source_note = release.source_note
	document.fields = [fields.destination, fields.task_time, fields.updated_at, release, reported,
		fields.person_number, fields.order_number, fields.department_job_number]


static func _field(id: String, label: String, value: Variant, subject: StringName,
		owner: StringName, value_type: String = "string") -> DocumentFieldDefinition:
	var field := Docs.field(id, value, value_type)
	field.display_value = label
	field.subject_type = subject
	field.subject_id = owner
	return field
