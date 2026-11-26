extends RefCounted
## 纯测试文书。字段标签用于阅读，引用使用独立的稳定 ID 和原始标量。

const Docs := preload("res://tests/fixtures/runtime/test_documents.gd")
const PERSON := &"P-07-204815"
const DISPATCH := &"TEST_BASELINE_B"
const FLOOR := &"181"
const JOB := "LG-02-1184"
const ORDER := "LG-TR-4204-083"
const PERIOD := "第 42 周期第 04 日"
const TASK_TIME := PERIOD + " 09:00–12:00"

const ROLE := "content_baseline/role_certificate"
const ORDER_DOC := "content_baseline/transfer_order"
const PERSONNEL := "content_baseline/personnel"
const DUTY := "content_baseline/duty_record"
const ARCHIVE := "content_baseline/floor_181"


static func definitions() -> Array[DocumentDefinition]:
	var role := Docs.document(ROLE, &"passenger_upload", 1, &"department_role_certificate", PERSON)
	role.title = "部门岗位证明"
	role.source.source_id = &"后勤部人员组（测试）"
	role.source.origin_ref = "岗位登记 / " + JOB
	role.source.updated_at = ""
	role.original_text = "后勤部人员组出具本证明。赵明远登记为后勤物资转运员，承担物资领取、运送和交接。具体任务由当次派工单列明。"
	role.fields = [_person_number(), _job_number(),
		_field("role", "岗位：后勤物资转运员", "后勤物资转运员", &"passenger", PERSON)]

	var order := Docs.document(ORDER_DOC, &"passenger_upload", 1, &"transfer_work_order", PERSON)
	order.title = "物资转运当次派工单"
	order.source.source_id = &"后勤部调度台（测试）"
	order.source.origin_ref = "物资转运派工台账 / " + ORDER
	order.source.updated_at = PERIOD + " 08:10"
	order.original_text = (
		"派工单号：%s\n人员：赵明远（%s）\n目的地：181 层\n作业时段：%s\n\n" % [ORDER, PERSON, TASK_TIME]
		+ "后勤部调度台签发 · 文书 v1 · 08:10\n\n任务说明\n"
		+ "从总仓领取已封装的常规补给，运送至 181 层收货点。与楼层接收人员核对外包装上的批次标记及件数，依次交接。\n\n"
		+ "将待签收的补给放在收货点内侧，保持门口通道畅通。交接完毕后将签收凭条交回调度台。")
	order.fields = _task_fields()
	order.fields.append(_field("issued_at", "派工单签发：08:10", PERIOD + " 08:10", &"dispatch", DISPATCH))

	var personnel := Docs.document(PERSONNEL, &"personnel_record", 1, &"personnel_record", PERSON)
	personnel.title = "赵明远人员档案"
	personnel.source.source_id = &"人员档案室（测试）"
	personnel.source.origin_ref = "人员登记索引 / " + String(PERSON)
	personnel.source.updated_at = ""
	personnel.original_text = "赵明远登记于后勤部物资转运组。岗位记录用于人员识别及当班任务查询。"
	personnel.fields = [_person_number(), _job_number(),
		_field("department", "部门：后勤部物资转运组", "后勤部物资转运组", &"passenger", PERSON)]

	var duty := Docs.document(DUTY, &"duty_record", 1, &"duty_record", PERSON)
	duty.title = "当班排班与工作任务记录"
	duty.source.source_id = &"后勤部当班记录（测试）"
	duty.source.origin_ref = "当班排班台账 / " + PERIOD + " / " + JOB
	duty.source.updated_at = PERIOD + " 08:20"
	duty.original_text = (
		"来源：后勤部当班记录 · 文书 v1\n排班栏更新：第 42 周期第 04 日 08:20\n\n当班交接\n"
		+ "赵明远负责本时段的常规补给转运。楼层收货点核对外包装上的批次标记及件数，接收人签收后回收凭条，供班末汇总。\n\n"
		+ "总仓出库栏引用总仓台账回传摘要，出库时间与回传时间依原始顺序照录。")
	duty.fields = _task_fields()
	duty.fields.append(_field("updated_at", "排班记录更新：08:20", duty.source.updated_at, &"dispatch", DISPATCH))
	var release := _field("warehouse_release",
		"总仓出库：08:25，08:26 回传。总仓已将当次派工单对应的常规补给封装出库，"
		+ "并向后勤部当班记录回传交接摘要。收货人员可按外包装上的批次标记逐件核对。",
		PERIOD + " 08:25", &"dispatch", DISPATCH)
	release.source = DocumentSourceDefinition.new()
	release.source.source_id = &"总仓出库台账（测试）"
	release.source.kind = &"duty_record"
	release.source.origin_ref = "总仓出库台账 / " + ORDER
	release.source.source_version = "1"
	release.source.updated_at = PERIOD + " 08:26"
	release.source_note = "引自总仓出库台账的回传摘要。出库 08:25，08:26 回传至当班记录。"
	duty.fields.append(release)

	var archive := Docs.document(ARCHIVE, &"floor_archive", 1, &"floor_archive")
	archive.owner_type = &"floor"
	archive.owner_id = FLOOR
	archive.title = "181 楼层档案"
	archive.source.source_id = &"楼层档案室（测试）"
	archive.source.origin_ref = "楼层档案 / 181"
	archive.source.updated_at = ""
	archive.original_text = "181 层设有常规补给收货点。物资由楼层接收人员登记，交接完成后送往各存放区。"
	archive.fields = [
		_field("current_function", "后勤物资接收", "后勤物资接收", &"floor", FLOOR),
		_field("current_area", "常规补给收货点", "常规补给收货点", &"floor", FLOOR),
		_field("administrative_access_conditions", "常规停靠，当班接收", "常规停靠，当班接收", &"floor", FLOOR),
	]
	return [role, order, personnel, duty, archive]


static func _task_fields() -> Array[DocumentFieldDefinition]:
	return [
		_field("order_number", "派工单号：" + ORDER, ORDER, &"dispatch", DISPATCH),
		_person_number(),
		_job_number(),
		_field("destination", "目的地：181 层", String(FLOOR), &"floor", FLOOR, "floor_id"),
		_field("task_time", "作业时段：" + TASK_TIME, TASK_TIME, &"dispatch", DISPATCH),
	]


static func _person_number() -> DocumentFieldDefinition:
	return _field("person_number", "人员：赵明远（%s）" % PERSON, String(PERSON), &"passenger", PERSON)


static func _job_number() -> DocumentFieldDefinition:
	return _field("department_job_number", "部门工号：" + JOB, JOB, &"passenger", PERSON)


static func _field(id: String, label: String, value: String, subject_type: StringName,
		subject_id: StringName, type: String = "string") -> DocumentFieldDefinition:
	var field := Docs.field(id, value, type)
	field.display_value = label
	field.subject_type = subject_type
	field.subject_id = subject_id
	return field
