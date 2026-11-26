extends RefCounted

const Fixture := preload("res://tests/fixtures/runtime/test_content_baseline.gd")
const Docs := preload("res://tests/fixtures/runtime/test_content_baseline_documents.gd")
const Refs := preload("res://tests/fixtures/runtime/test_documents.gd")
const ReadingDocs := preload("res://tests/fixtures/runtime/test_w_reading_documents.gd")
const ReadingStyle := preload("res://tests/preview/w_reading_document_style.gd")
const DocumentLayout := preload("res://tests/preview/w_document_layout.gd")
const FieldControl := preload("res://scripts/ui/document_field_control.gd")
const PassengerState := MonitorStageController3D.PassengerPresentationState


func run(t: Variant, tree: SceneTree) -> void:
	var original_size := tree.root.size
	tree.root.size = Vector2i(1920, 1080)
	await _read_and_transport_worker(t, tree)
	await _transport_resident(t, tree)
	tree.root.size = original_size
	print("CONTENT BASELINE TESTS COMPLETE")


func _read_and_transport_worker(t: Variant, tree: SceneTree) -> void:
	var fixture := Fixture.new()
	var main := fixture.prepare_scene(true)
	var documents := ContentRegistry.get_dispatch(String(Fixture.CASE_B)).documents
	var before := documents.map(func(document: DocumentDefinition) -> Dictionary: return document.snapshot())
	ReadingDocs.apply(documents)
	_assert_reading_data(t, before, documents)
	var manager := _add_scene(t, main)
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	var terminal := main.find_child("核验终端", true, false) as VerificationTerminal3D
	terminal.slide_duration = 0.01
	var workspace := terminal.workspace
	workspace.desk.child_entered_tree.connect(_apply_layout.call_deferred)
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var console := router.get_main_interface()
	var left := router.get_left_interface()
	var right := router.get_right_interface()
	var results: Array[DispatchResult] = []
	manager.dispatch_completed.connect(results.append)
	await fixture.start(main, true)
	var report := ContentValidator.validate_content(ContentRegistry.get("_ordered_floors"),
		ContentRegistry.get("_passengers_by_id").values(), ContentRegistry.get("_dispatches_by_id").values(),
		[fixture.shift(false)])
	t.assert_false("内容基准 / 两单与文书通过契约校验 " + str(report.get_errors()), report.has_errors())

	var session := manager.get_document_session_id()
	t.assert_equal("内容基准 / 登舱前未提交", [], manager.get_document_events(session))
	console.request_open_door()
	await _finish_door(stage, tree)
	t.assert_equal("内容基准 / 赵明远登舱", PassengerState.CABIN, stage.get_passenger_presentation_state())
	var received := manager.get_received_materials(session)
	t.assert_equal("内容基准 / 岗位证明和派工单原子接收", 2, received.size())
	var events := manager.get_document_events(session)
	t.assert_equal("内容基准 / 恰有一个乘客提交事件", 1, events.size())
	if events.size() == 1:
		t.assert_equal("内容基准 / 初始批次的精确文书引用",
			[Refs.ref(Docs.ROLE), Refs.ref(Docs.ORDER_DOC)], events[0].document_refs)
	console.request_close_door()
	await _finish_door(stage, tree)

	var cabin := main.get_node("三维操作舱") as CabinViewController3D
	cabin._start_turn(1)
	await cabin.facing_changed
	left.show_passenger_record()
	t.assert_equal("内容基准 / 浏览左台未提前取得", 2, manager.get_acquired_documents(session).size())
	left.retrieve_current_document()
	t.assert_equal("内容基准 / 左台人员档案单份调阅", "left",
		manager.get_acquired_document(session, Refs.ref(Docs.PERSONNEL)).get("route"))
	t.assert_true("内容基准 / 当班记录仍待调阅",
		manager.get_acquired_document(session, Refs.ref(Docs.DUTY)).is_empty())
	if terminal.target_open:
		terminal.set_open(false)
		await terminal.slide_finished
	left.show_passenger_record()
	left.retrieve_current_document()
	t.assert_equal("内容基准 / 左台当班记录独立调阅", "left",
		manager.get_acquired_document(session, Refs.ref(Docs.DUTY)).get("route"))
	await tree.create_timer(0.06).timeout
	workspace.close_window(Docs.PERSONNEL + "@1")
	workspace.open_document(Refs.ref(Docs.ROLE))
	await tree.process_frame
	var role := workspace.windows.get(Docs.ROLE + "@1") as DocumentWindow
	t.assert_true("文书减法 / 岗位证绘制持证人、资质和签注", role != null
		and role._field_labels.has_all(["person_number", "qualification", "endorsement"]))
	if role != null:
		await _assert_role_card(t, tree, manager, workspace, role)
		workspace.close_window(Docs.ROLE + "@1")
	workspace.open_document(Refs.ref(Docs.ORDER_DOC))
	workspace.arrange_button.pressed.emit()
	await tree.create_timer(0.06).timeout
	await _read_two_documents(t, tree, manager, workspace, session)
	await _assert_layout_history(t, tree, manager, workspace, session)

	terminal.set_open(false)
	_input_floor(right, "181")
	t.assert_equal("内容基准 / 右台查询摘要", "后勤物资接收", right.get_destination_presentation().get("current_function"))
	t.assert_true("内容基准 / 右台查询完成前 W 无档案",
		manager.get_acquired_document(session, Refs.ref(Docs.ARCHIVE)).is_empty())
	right.request_retrieve_floor_archive()
	t.assert_equal("内容基准 / 181 档案右台调阅", "right",
		manager.get_acquired_document(session, Refs.ref(Docs.ARCHIVE)).get("route"))
	t.assert_true("内容基准 / 右台调阅打开 W 档案窗口", workspace.windows.has(Docs.ARCHIVE + "@1"))
	terminal.set_open(false)
	await tree.create_timer(0.06).timeout
	await _travel(right, manager, "901")
	t.assert_true("内容基准 / 901 到站保持关门及乘客在舱", manager.get_current_floor() == "901"
		and not manager.is_cabin_door_open() and manager.is_passenger_onboard())
	await _travel(right, manager, "181")
	t.assert_equal("内容基准 / 未开门改送到 181", "181", manager.get_current_floor())
	console.request_open_door()
	t.assert_equal("内容基准 / 到站开门仍等待离舱回执", DispatchPhase.DROPOFF_FEEDBACK, manager.get_case_phase())
	await _finish_door(stage, tree)
	t.assert_equal("内容基准 / 赵明远实际离舱", PassengerState.EXITED, stage.get_passenger_presentation_state())
	t.assert_equal("内容基准 / 未关门没有结单", 0, results.size())
	console.request_close_door()
	await _finish_door(stage, tree)
	t.assert_equal("内容基准 / 离舱关门后恰结单一次", 1, results.size())
	if results.size() == 1:
		var result := results[0]
		t.assert_equal("内容基准 / 结单保留原请求", &"181", result.requested_floor_id)
		t.assert_equal("内容基准 / 结单实际离舱层", &"181", result.destination_floor_id)
		t.assert_equal("内容基准 / 结单保留两段实际行程", ["901", "181"],
			result.travel_legs.map(func(leg: Dictionary) -> String: return leg.arrived_floor_id))
		t.assert_equal("内容基准 / 结单保留五份文书及两份历史版", 7, result.acquired_information.size())
	t.assert_true("内容基准 / 结单撤销旧资料会话", manager.get_acquired_documents(session).is_empty()
		and workspace.windows.is_empty())
	main.free()
	fixture.restore()


func _apply_layout(child: Node) -> void:
	if is_instance_valid(child) and child is DocumentWindow:
		DocumentLayout.apply(child)


func _assert_role_card(t: Variant, tree: SceneTree, manager: DemoFlowManager,
		workspace: VerificationWorkspace, role: DocumentWindow) -> void:
	var card := role.body.get_node_or_null("DepartmentRoleCertificate") as Control
	t.assert_true("卡面 / 岗位证使用独立场景", card != null)
	if card == null:
		return
	var face := card.get_node("CardFace") as Control
	var artwork := face.get_node("CardArtwork") as TextureRect
	var mark := face.get_node("DepartmentMark") as TextureRect
	var portrait := face.get_node("PhotoFrame/Portrait") as TextureRect
	t.assert_true("卡面 / 独立 Aseprite 图层以 nearest 导入原尺寸",
		artwork.texture.get_size() == Vector2(280, 175) and mark.texture.get_size() == Vector2(27, 27)
		and portrait.texture.get_size() == Vector2(70, 85) and artwork.texture_filter == Control.TEXTURE_FILTER_NEAREST
		and mark.texture_filter == Control.TEXTURE_FILTER_NEAREST and portrait.texture_filter == Control.TEXTURE_FILTER_NEAREST)
	t.assert_true("卡面 / 标题提示保留取得渠道、版本和出处，正文没有信息行",
		role.title_label.tooltip_text.contains("乘客提交") and role.title_label.tooltip_text.contains("文书 v1")
		and role.title_label.tooltip_text.contains(role.receipt.document.source.origin_ref)
		and role.body.get_child_count() == 2 and role.scroll.get_theme_stylebox("panel").bg_color.get_luminance() < 0.26)
	t.assert_true("卡面 / 工号使用同一字段控件并位于卡内",
		face.get_node("DepartmentNumber").is_ancestor_of(role._field_labels.department_job_number))
	var qualification := role._field_labels.qualification as Label
	var field := qualification.get_parent() as FieldControl
	t.assert_true("卡面 / 原快照的资质字段使用共用控件且可聚焦", field != null
		and card.is_ancestor_of(field) and role.focus_controls().has(field.button)
		and qualification.text == role.receipt.document.fields.qualification.display_value)
	role.size = Vector2(740, 600)
	role.constrain()
	await tree.process_frame
	await tree.process_frame
	t.assert_true("卡面 / 宽窗等比放大并贴合阅读区两边", face.scale.x > 1.0
		and (face.size * face.scale).distance_to(role.scroll.size) < 2.0)
	var grip := role.get_child(role.get_child_count() - 1) as Control
	var start := grip.get_global_transform_with_canvas() * (grip.size * 0.5)
	var before := role.size
	var viewport := role.get_viewport()
	var drag := InputEventMouseMotion.new()
	drag.position = start
	viewport.push_input(drag, true)
	var press := InputEventMouseButton.new()
	press.position = start
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	viewport.push_input(press, true)
	drag = InputEventMouseMotion.new()
	drag.position = start - Vector2(96, 0)
	viewport.push_input(drag, true)
	var release := InputEventMouseButton.new()
	release.position = drag.position
	release.button_index = MOUSE_BUTTON_LEFT
	viewport.push_input(release, true)
	await tree.process_frame
	await tree.process_frame
	t.assert_true("卡面 / 水平拖动角柄时宽高联动并维持阅读区比例",
		role.size.x < before.x and role.size.y < before.y
		and (face.size * face.scale).distance_to(role.scroll.size) < 2.0)
	role.size.x = 340.0
	role.constrain()
	await tree.process_frame
	await tree.process_frame
	t.assert_true("卡面 / 窄窗等比缩放且保留原设计尺寸", face.scale.x < 1.0
		and is_equal_approx(face.scale.x, face.scale.y) and face.size == Vector2(560, 350))
	var hit := field.button.get_global_transform_with_canvas() * (field.button.size * 0.5)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = hit
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		role.get_viewport().push_input(click, true)
	t.assert_equal("卡面 / 缩放后用鼠标取得固定版本的资质字段",
		Refs.ref(Docs.ROLE, 1, "qualification"), workspace._slots[0])
	await workspace._locate_evidence(0)
	t.assert_true("卡面 / 由证据槽恢复嵌套字段的定位", role._located_field == qualification
		and (field.get_meta("slot_badge") as Label).text == "A")
	var narrow_scale := face.scale.x
	role.size.y = 190.0
	role.constrain()
	await tree.process_frame
	await tree.process_frame
	t.assert_true("卡面 / 受限于高度时同步收窄并贴合阅读区", face.scale.x < narrow_scale
		and (face.size * face.scale).distance_to(role.scroll.size) < 2.0 and not role.scroll.get_v_scroll_bar().visible)
	var revised: DocumentDefinition
	for document in manager.get_active_dispatch().documents:
		if document.document_id == Docs.ROLE:
			revised = document.duplicate(true)
			break
	revised.version = 2
	manager.get_active_dispatch().documents.append(revised)
	t.assert_true("卡面 / 取得新版岗位证", manager.receive_passenger_batch(
		manager.get_document_session_id(), &"role-card:v2", [Refs.ref(Docs.ROLE, 2)]).succeeded)
	workspace.open_document(Refs.ref(Docs.ROLE, 2))
	var latest := workspace.windows.get(Docs.ROLE + "@2") as DocumentWindow
	t.assert_true("卡面 / 新版有独立卡面与历史入口，原 A 槽仍在原版", latest != null
		and latest.body.has_node("DepartmentRoleCertificate") and latest.history_button.visible
		and latest._selected_fields.is_empty() and role._selected_fields.get("qualification", -1) == 0)
	workspace.close_window(Docs.ROLE + "@2")
	workspace._clear_review_field(0)


func _assert_layout_history(t: Variant, tree: SceneTree, manager: DemoFlowManager,
		workspace: VerificationWorkspace, session: int) -> void:
	var dispatch := manager.get_active_dispatch()
	var original: DocumentDefinition
	for document in dispatch.documents:
		if document.document_id == Docs.ORDER_DOC:
			original = document
			break
	var revised := original.duplicate(true) as DocumentDefinition
	revised.version = 2
	dispatch.documents.append(revised)
	t.assert_true("版式 / 派工单可取得新版", manager.receive_passenger_batch(
		session, &"layout-preview:version", [Refs.ref(Docs.ORDER_DOC, 2)]).succeeded)
	workspace.close_window(Docs.ORDER_DOC + "@1")
	workspace.open_document(Refs.ref(Docs.ORDER_DOC, 2))
	await tree.process_frame
	var latest := workspace.windows.get(Docs.ORDER_DOC + "@2") as DocumentWindow
	var has_history := latest != null and latest.history_button.visible and latest.history_list.get_child_count() == 1
	t.assert_true("版式 / 新版表单仍提供历史版入口", has_history and latest.body.has_node("TransferWorkOrder"))
	if not has_history:
		return
	latest.history_button.button_pressed = true
	(latest.history_list.get_child(0) as Button).pressed.emit()
	await tree.process_frame
	await tree.process_frame
	var old := workspace.windows.get(Docs.ORDER_DOC + "@1") as DocumentWindow
	t.assert_true("版式 / 从历史恢复原版及 A 槽角标", old != null and old.body.has_node("TransferWorkOrder")
		and old._selected_fields.get("destination", -1) == 0 and latest._selected_fields.is_empty())
	await workspace._locate_evidence(0)
	t.assert_true("版式 / 证据槽定位到原版本与字段", old != null
		and old._located_field == old._field_labels.destination
		and workspace._slots[0] == Refs.ref(Docs.ORDER_DOC, 1, "destination"))


func _assert_reading_data(t: Variant, before: Array, documents: Array[DocumentDefinition]) -> void:
	for index in documents.size():
		var previous: Dictionary = before[index]
		var current := documents[index].snapshot()
		var id: String = current.document_id
		if id not in [Docs.ROLE, Docs.ORDER_DOC, Docs.DUTY]:
			t.assert_equal("文书减法 / 其他文书完整保留 " + id, previous, current)
			continue
		for key in ["document_id", "owner_type", "owner_id", "version", "material_type", "source"]:
			t.assert_equal("文书减法 / 保留文书身份及来源 " + id + " / " + key, previous[key], current[key])
		for field_id in previous.fields:
			var field: Dictionary = current.fields.get(field_id, {}).duplicate()
			if not field.is_empty():
				field.display_value = previous.fields[field_id].display_value
			t.assert_equal("文书减法 / 保留结构化字段 " + id + " / " + field_id, previous.fields[field_id], field)


func _read_two_documents(t: Variant, tree: SceneTree, manager: DemoFlowManager,
		workspace: VerificationWorkspace, session: int) -> void:
	var order := workspace.windows.get(Docs.ORDER_DOC + "@1") as DocumentWindow
	var duty := workspace.windows.get(Docs.DUTY + "@1") as DocumentWindow
	t.assert_true("内容基准 / 派工与当班记录同时可见", order != null and duty != null
		and order.is_visible_in_tree() and duty.is_visible_in_tree())
	if order == null or duty == null:
		return
	var face := order.body.get_node_or_null("TransferWorkOrder/FormFace") as Panel
	t.assert_true("版式 / 派工单使用独立固定表单", face != null)
	if face == null:
		return
	var time := order._field_labels.task_time as Label
	var person := order._field_labels.person_number as Label
	t.assert_true("版式 / 人员与时段并排且保留时间字段内容",
		time.global_position.x > person.global_position.x and is_equal_approx(time.global_position.y, person.global_position.y)
		and time.text == order.receipt.document.fields.task_time.display_value)
	t.assert_true("版式 / 派工单 W 来源在标题提示，正文只有固定表单和可展开历史",
		order.title_label.tooltip_text.contains(order.receipt.document.source.origin_ref)
		and order.title_label.tooltip_text.contains("来源版本 1") and order.body.get_child_count() == 2)
	t.assert_false("版式 / 当班记录保留既有呈现路径", DocumentLayout.apply(duty))
	ReadingStyle.apply(duty)
	t.assert_equal("版式 / 独立展示目的楼层编号", "181", order._field_labels.destination.text)
	t.assert_equal("文书减法 / 当班记录首行任务和地点", ReadingDocs.TASK, duty._field_labels.destination.text)
	t.assert_true("文书减法 / 深色台账和暖色派工单视觉区分",
		duty.scroll.get_theme_stylebox("panel").bg_color.get_luminance() < 0.2
		and face.get_theme_stylebox("panel").bg_color.get_luminance() > 0.7)
	t.assert_true("字段反馈 / 亮暗底色使用不同的高对比文字",
		duty._field_labels.destination.get_theme_color("font_color").get_luminance() > 0.7
		and order._field_labels.destination.get_theme_color("font_color").get_luminance() < 0.2)
	t.assert_false("内容基准 / 整理后两窗无重叠", order.get_rect().intersects(duty.get_rect()))
	t.assert_equal("内容基准 / 派工单原始来源版本", ["passenger_upload", "1", 1],
		[order.receipt.document.source.kind, order.receipt.document.source.source_version, order.document_ref.version])
	t.assert_equal("内容基准 / 当班记录原始来源版本", ["duty_record", "1", 1],
		[duty.receipt.document.source.kind, duty.receipt.document.source.source_version, duty.document_ref.version])
	var warehouse := manager.get_acquired_field(session, Refs.ref(Docs.DUTY, 1, "warehouse_release"))
	var from_warehouse: bool = not warehouse.is_empty() and warehouse.source.source_id == "总仓出库台账（测试）" \
		and warehouse.source_note.contains("08:26") and warehouse.acquisition.route == "left" \
		and warehouse.acquisition.document_source.source_id == "后勤部当班记录（测试）"
	t.assert_true("内容基准 / 总仓引用保留原出处及当班记录取得渠道", from_warehouse)
	var reported := manager.get_acquired_field(session, Refs.ref(Docs.DUTY, 1, "warehouse_reported_at"))
	t.assert_true("文书减法 / 08:26 回传和 08:20 排班快照各保留出处", not reported.is_empty()
		and reported.comparable_value == Docs.PERIOD + " 08:26" and reported.source == warehouse.source
		and reported.acquisition.document_source.updated_at == Docs.PERIOD + " 08:20"
		and reported.acquisition.document_source.source_id != reported.source.source_id)
	for field_id in ["order_number", "person_number", "department_job_number", "destination", "task_time"]:
		var a := manager.get_acquired_field(session, Refs.ref(Docs.ORDER_DOC, 1, field_id))
		var b := manager.get_acquired_field(session, Refs.ref(Docs.DUTY, 1, field_id))
		t.assert_true("内容基准 / 两文书字段一致 " + field_id, not a.is_empty() and not b.is_empty()
			and a.comparison_key == b.comparison_key and a.comparable_value == b.comparable_value)
	# 同样缩短两窗，电子表单等比适配，长记录保留独立滚动。
	var form_scale := face.scale.x
	for window: DocumentWindow in [order, duty]:
		window.size.y = 220
		window.constrain()
	await tree.create_timer(0.06).timeout
	t.assert_true("版式 / 缩小派工单后比例与阅读区一致且无需滚动",
		face.scale.x < form_scale and is_equal_approx(face.scale.x, face.scale.y)
		and (face.size * face.scale).distance_to(order.scroll.size) < 2.0 and order.get_reading_position() == 0)
	duty.scroll_by(10000)
	await tree.process_frame
	t.assert_true("内容基准 / 当班记录长中文内容可滚动", duty.get_reading_position() > 0)
	var floor_field := order._field_labels.destination.get_parent() as FieldControl
	var hit := floor_field.button.get_global_transform_with_canvas() * (floor_field.button.size * 0.5)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = hit
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		order.get_viewport().push_input(click, true)
	_select_field(duty, "destination")
	t.assert_equal("内容基准 / 对应字段以固定版本进入两个证据槽", [
		Refs.ref(Docs.ORDER_DOC, 1, "destination"), Refs.ref(Docs.DUTY, 1, "destination")], workspace._selected_refs())
	t.assert_false("内容基准 / 可验证真实业务的质疑提交", workspace._challenge.disabled)
	workspace._challenge.pressed.emit()
	t.assert_equal("内容基准 / 无预设关系的相同目的地获得中性反馈",
		"暂未找到需要进一步说明的依据。", workspace._review_feedback.text)
	t.assert_true("内容基准 / 无有效质疑、索证或剧情回应",
		manager.get_contradiction_challenges(session).is_empty() and manager.get_material_requests(session).is_empty()
		and manager.get_review_deliveries(session).is_empty() and manager.get_passenger_events().is_empty())


func _transport_resident(t: Variant, tree: SceneTree) -> void:
	var fixture := Fixture.new()
	var main := fixture.prepare_scene(false)
	var manager := _add_scene(t, main)
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	var console := router.get_main_interface()
	var results: Array[DispatchResult] = []
	manager.dispatch_completed.connect(results.append)
	await fixture.start(main, false)
	var session := manager.get_document_session_id()
	t.assert_equal("内容基准 / 林秀英从 402 接乘", "402", manager.get_current_floor())
	console.request_open_door()
	await _finish_door(stage, tree)
	var events := manager.get_document_events(session)
	t.assert_true("内容基准 / 登舱自动完成零份材料初始提交", events.size() == 1
		and events[0].route == "passenger" and events[0].document_refs.is_empty()
		and manager.get_received_materials(session).is_empty())
	console.request_close_door()
	await _finish_door(stage, tree)
	await _travel(router.get_right_interface(), manager, "901")
	t.assert_equal("内容基准 / 不打开 W 或左台直接运送到 901", "901", manager.get_current_floor())
	console.request_open_door()
	await _finish_door(stage, tree)
	t.assert_equal("内容基准 / 林秀英实际离舱", PassengerState.EXITED, stage.get_passenger_presentation_state())
	console.request_close_door()
	await _finish_door(stage, tree)
	t.assert_true("内容基准 / 林秀英结单并进入下一单", results.size() == 1
		and results[0].destination_floor_id == &"901" and results[0].acquired_information.is_empty()
		and manager.get_pickup_floor() == "703")
	main.free()
	fixture.restore()


func _add_scene(t: Variant, main: Node) -> DemoFlowManager:
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	manager.movement_duration_seconds = 0.05
	main.get_node("值守入口").sit_up_duration = 0.05
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	stage.boarding_to_threshold_duration = 0.01
	stage.boarding_to_cabin_duration = 0.01
	stage.disembark_to_threshold_duration = 0.01
	stage.disembark_to_outside_duration = 0.01
	stage.disembark_to_exit_duration = 0.01
	t.add_child(main)
	return manager


func _finish_door(stage: MonitorStageController3D, tree: SceneTree) -> void:
	var player := stage.get_door_visual().get_animation_player()
	if player.is_playing():
		player.advance(2.0)
	for frame in 120:
		await tree.process_frame
		if not stage.is_presentation_busy():
			return


func _input_floor(right: DestinationControlInterface, floor_id: String) -> void:
	right.clear_destination_input()
	for digit: String in floor_id:
		right.append_destination_digit(digit)


func _travel(right: DestinationControlInterface, manager: DemoFlowManager, floor_id: String) -> void:
	_input_floor(right, floor_id)
	right.request_submit_destination()
	if manager.is_elevator_moving():
		await manager.elevator_movement_completed


func _select_field(window: DocumentWindow, field_id: String) -> void:
	for button: Button in window._review_buttons:
		if button.get_meta("review_ref").field_id == field_id:
			button.pressed.emit()
			return
