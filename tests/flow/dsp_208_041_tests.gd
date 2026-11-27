extends RefCounted
## 正式目录、实际对白解析器和真实摘录收件通道。运输联锁另走实体操作台。

const MAIN := preload("res://scenes/main/main_3d.tscn")
const ExcerptBuilder := preload("res://scripts/dialogue/call_excerpt_builder.gd")
const Documents := preload("res://scripts/ui/document_body_renderer.gd")
const ORDER := "dsp-208-041/work_order_114"
const ROLE := "dsp-208-041/role_certificate"
const DUTY := "dsp-208-041/duty"
const FLOOR_228 := "registry/floor/228"


func run(t: Variant, tree: SceneTree) -> void:
	var report := ContentRegistry.validate_all_content()
	t.assert_false("DSP-208-041 / 正式内容校验 " + str(report.get_errors()), report.has_errors())
	if report.has_errors():
		return

	await _real_console_route(t, tree)
	var manager := DemoFlowManager.new()
	manager.initial_floor = "208"
	manager.movement_duration_seconds = 0.01
	manager.set_travel_busy_query(func() -> bool: return false)
	t.add_child(manager)
	var adapter := DialogueManagerAdapter.new()
	t.add_child(adapter)
	adapter.bind_flow_manager(manager)
	manager.set_review_delivery_ready(adapter.can_accept_review)

	var session := await _board(t, manager, adapter)
	await _check_reference_links(t, tree, manager)
	_open_reference(t, manager, session, "W-OP-QUICK")
	t.assert_false("DSP / 速查页不能代替完整规程索证",
		manager.submit_material_request(session, &"quick", _ref("OP-STD-01-QUICK", "clause_3_4")).succeeded)
	t.assert_equal("DSP / 运行联锁条款可引用，但不能作为本单单槽索证", &"INVALID_CLAUSE",
		manager.submit_material_request(session, &"safety", _ref("OP-STD-01", "clause_1_2")).code)
	t.assert_true("DSP / 总规程 3.4 索证",
		manager.submit_material_request(session, &"q1", _ref("OP-STD-01", "clause_3_4")).succeeded)
	var oral := await _present(t, manager, adapter, "q1", true)
	t.assert_equal("DSP / 取得唯一原派工单", 1, _order_receipts(manager, session))
	await _retrieve_duty(t, manager, session)
	await _check_document_faces(t, tree, manager, session)
	var claim := _excerpt_ref(manager, "claim")
	t.assert_true("DSP / 索证后用初始陈述和排班走 Q2-A",
		manager.submit_document_challenge(session, &"q2a", _ref(DUTY, "destination"), claim).succeeded)
	await _present(t, manager, adapter, "q2a", true)
	var previous := manager.get_review_deliveries(session).size()
	manager.submit_document_challenge(session, &"q2_repeat", claim, _ref(DUTY, "destination"))
	t.assert_equal("DSP / Q1、Q2-A 后不能再重放 Q2-B", previous, manager.get_review_deliveries(session).size())
	t.assert_equal("DSP / Q2-A 不再补件", 1, _order_receipts(manager, session))
	_open_reference(t, manager, session, "ME-OP-04")
	var revised_ref := oral.duplicate()
	revised_ref.version = 2
	t.assert_false("DSP / 伪造摘录版本不可当作 Q3 依据",
		manager.submit_document_challenge(session, &"invalid", revised_ref, _ref("ME-OP-04", "article_3")).succeeded)
	t.assert_true("DSP / 真实口头改派摘录和部门第三条触发 Q3",
		manager.submit_document_challenge(session, &"q3", oral, _ref("ME-OP-04", "article_3")).succeeded)
	var admission := await _present(t, manager, adapter, "q3", true)
	_retrieve_228(t, manager, session)
	var other_line := admission.duplicate()
	other_line.field_id = "utterance_002"
	t.assert_false("DSP / Q3 第二句不是 Q4 所需认领字段",
		manager.submit_document_challenge(session, &"wrong_line", other_line, _ref(FLOOR_228, "administrative_access_conditions")).succeeded)
	t.assert_true("DSP / Q4 精确使用坦白第一句及 228 档案",
		manager.submit_document_challenge(session, &"q4", admission, _ref(FLOOR_228, "administrative_access_conditions")).succeeded)
	await _present(t, manager, adapter, "q4")
	await _finish_route(t, manager, adapter, "228", "exit_228_disclosed")
	var completed := manager.shift_runner.get_completed_results().back() as DispatchResult
	t.assert_equal("DSP / 结单记本单实际已交付问题", [&"Q1", &"Q2A", &"Q3", &"Q4"], completed.answered_reviews)

	session = await _board(t, manager, adapter)
	await _retrieve_duty(t, manager, session)
	claim = _excerpt_ref(manager, "claim")
	t.assert_true("DSP / 初始陈述与当班 206 触发 Q2-B",
		manager.submit_document_challenge(session, &"q2b", claim, _ref(DUTY, "destination")).succeeded)
	oral = await _present(t, manager, adapter, "q2b", true)
	_open_reference(t, manager, session, "OP-STD-01")
	var again := manager.submit_material_request(session, &"q1_after_q2b", _ref("OP-STD-01", "clause_3_4"))
	t.assert_equal("DSP / Q2-B 后 Q1 返回原单已取得", &"ALREADY_PROVIDED", again.code)
	t.assert_equal("DSP / 重复索证只确认原派工单收件", "已收到原派工单 #114。", again.message)
	manager.submit_document_challenge(session, &"q2_again", claim, _ref(DUTY, "destination"))
	t.assert_equal("DSP / 直接路径只处理一次 Q2", 1, manager.get_review_deliveries(session).size())
	t.assert_equal("DSP / 两个入口共用 #114 取得事件", 1, _order_receipts(manager, session))
	t.assert_equal("DSP / 第二阶段原申报地仍可离舱", "228", manager.get_dispatch_to())
	await _finish_route(t, manager, adapter, "228", "exit_228")

	session = await _board(t, manager, adapter)
	_open_reference(t, manager, session, "ME-OP-04")
	t.assert_false("DSP / 部门第三条不能单槽索证",
		manager.submit_material_request(session, &"me3", _ref("ME-OP-04", "article_3")).succeeded)
	t.assert_true("DSP / 部门第二条可索证",
		manager.submit_material_request(session, &"me2", _ref("ME-OP-04", "article_2")).succeeded)
	oral = await _present(t, manager, adapter, "q1", true)
	_retrieve_228(t, manager, session)
	t.assert_true("DSP / 228 访问要求也能质疑授权",
		manager.submit_document_challenge(session, &"q3_right", oral, _ref(FLOOR_228, "administrative_access_conditions")).succeeded)
	await _present(t, manager, adapter, "q3")
	await _finish_route(t, manager, adapter, "206", "exit_206_disclosed")

	await _board(t, manager, adapter)
	await _finish_route(t, manager, adapter, "206", "exit_206")
	await _board(t, manager, adapter)
	await _finish_route(t, manager, adapter, "205", "exit_205")
	await _board(t, manager, adapter)
	await _travel(t, manager, "228")
	t.assert_false("DSP / 尚未开放舱门即可改送", manager.is_cabin_door_open())
	await _finish_route(t, manager, adapter, "208", "exit_208")
	completed = manager.shift_runner.get_completed_results().back() as DispatchResult
	t.assert_equal("DSP / 如实记到过 228 但最终在 208 离舱", ["228", "208"],
		completed.travel_legs.map(func(leg: Dictionary) -> String: return leg.arrived_floor_id))
	t.assert_false("DSP / 改送 208 与初始申报不同", completed.matches_requested_destination)

	adapter.queue_free()
	manager.queue_free()
	await tree.process_frame


func _board(t: Variant, manager: DemoFlowManager, adapter: DialogueManagerAdapter) -> int:
	t.assert_true("DSP / 正式值班可开始", manager.start_shift(ContentRegistry.get_all_shift_definitions()[0]))
	if manager.get_current_floor() != "208":
		await _travel(t, manager, "208")
	var session := manager.get_document_session_id()
	t.assert_true("DSP / 接乘时开门", manager.request_open_cabin_door().succeeded)
	t.assert_equal("DSP / 登舱只收到岗位证", [ROLE], manager.get_received_materials(session).map(
		func(receipt: Dictionary) -> String: return receipt.document.document_id))
	t.assert_true("DSP / 关门后开始初始陈述", manager.request_close_cabin_door().succeeded)
	await adapter.process_pending_events()
	var queued := _find_event(manager, "claim")
	if not queued.is_empty():
		t.assert_equal("DSP / 未呈现陈述不能先取得", &"EXCERPT_NOT_PRESENTED",
			manager.acquire_main_call_excerpt(session, queued.source_event_id).code)
	await _present(t, manager, adapter, "claim", true)
	return session


func _present(t: Variant, manager: DemoFlowManager, adapter: DialogueManagerAdapter,
		title: String, acquire := false) -> Dictionary:
	await adapter.process_pending_events()
	var event := _find_event(manager, title)
	t.assert_true("DSP / Dialogue Manager 交付 " + title, event.get("status") == "resolved")
	if event.is_empty() or event.get("status") != "resolved":
		return {}
	if title == "q3":
		t.assert_equal("DSP / 坦白交付两句冻结对白", 2, event.rows.size())
		t.assert_true("DSP / 坦白来自乘客原句", "没人改派，是我自己想去看风道数据" in event.rows[0].text)
	manager.note_passenger_event_drawn(event.session, event.source_event_id)
	manager.mark_passenger_event_presented(event.session, event.source_event_id)
	if acquire:
		t.assert_true("DSP / 实际主台摘录 " + title,
			manager.acquire_main_call_excerpt(event.session, event.source_event_id).succeeded)
	return _ref(ExcerptBuilder.document_id(event.source_event_id), "utterance_001")


func _find_event(manager: DemoFlowManager, title: String) -> Dictionary:
	for event: Dictionary in manager.get_passenger_events():
		if event.title == title:
			return event
	return {}


func _excerpt_ref(manager: DemoFlowManager, title: String) -> Dictionary:
	var event := _find_event(manager, title)
	return _ref(ExcerptBuilder.document_id(event.source_event_id), "utterance_001") if not event.is_empty() else {}


func _open_reference(t: Variant, manager: DemoFlowManager, session: int, id: String) -> void:
	t.assert_true("DSP / W 打开规程 " + id, manager.open_system_reference(session, _ref(id)).succeeded)


func _retrieve_duty(t: Variant, manager: DemoFlowManager, session: int) -> void:
	var records := manager.query_current_passenger_archive(session)
	t.assert_equal("DSP / 左台当前人事档案和排班", 2, records.size())
	t.assert_equal("DSP / 左台 09:00 为同步边界", "09:00", records.back().source.updated_at)
	t.assert_true("DSP / 左台仅取得实际档案", manager.retrieve_passenger_archive_document(
		session, &"dsp_duty", records.back()).succeeded)


func _retrieve_228(t: Variant, manager: DemoFlowManager, session: int) -> void:
	var archive := ContentRegistry.query_floor_archive("228", manager.get_active_dispatch())
	t.assert_equal("DSP / 228 使用全局真实档案", FLOOR_228, archive.document.document_id)
	t.assert_true("DSP / 228 查阅来源",
		manager.accept_right_lookup_result(session, &"dsp_228", [_ref(FLOOR_228)]).succeeded)


func _check_reference_links(t: Variant, tree: SceneTree, manager: DemoFlowManager) -> void:
	var workspace := VerificationWorkspace.new()
	workspace.size = Vector2(1050, 620)
	t.add_child(workspace)
	workspace.bind_port(manager.get_document_workspace_port())
	workspace.open_reference(_ref("OP-STD-01-QUICK"))
	var index := workspace.windows.get("OP-STD-01-QUICK@1") as DocumentWindow
	var links: Array[LinkButton] = []
	for control in index.focus_controls():
		if control is LinkButton:
			links.append(control)
	t.assert_equal("DSP / 速查的每个编号均有单独入口",
		["3.1", "3.2", "3.3", "3.4", "4.1", "4.2", "4.3", "1.2", "2.3"],
		links.map(func(link: LinkButton) -> String: return link.text))
	for link in links:
		link.pressed.emit()
		for frame in 3:
			await tree.process_frame
		var full := workspace.windows.get("OP-STD-01@1") as DocumentWindow
		t.assert_true("DSP / 速查打开同一个完整规程窗口 " + link.text,
			full != null and workspace.windows.size() == 2 and workspace._active_key == "OP-STD-01@1")
		if full == null:
			continue
		var expected := -1
		for block: Control in full.body.get_children():
			if block.get_meta("regulation_section", "") == link.text:
				var bar := full.scroll.get_v_scroll_bar()
				expected = roundi(clampf(block.position.y, 0.0, bar.max_value - bar.page))
				break
		t.assert_true("DSP / 完整规程滚动到对应条款 " + link.text,
			expected >= 0 and absi(full.scroll.scroll_vertical - expected) <= 1)
	var full := workspace.windows.get("OP-STD-01@1") as DocumentWindow
	t.assert_equal("DSP / 总规程 18 条都在正文内可引用", [
		"clause_1_1", "clause_1_2", "clause_1_3",
		"clause_2_1", "clause_2_2", "clause_2_3", "clause_2_4",
		"clause_3_1", "clause_3_2", "clause_3_3", "clause_3_4", "clause_3_5",
		"clause_4_1", "clause_4_2", "clause_4_3", "clause_5_1", "clause_5_2", "clause_5_3",
	], _inline_clause_ids(full))
	workspace.open_reference(_ref("ME-OP-04"))
	var department := workspace.windows.get("ME-OP-04@1") as DocumentWindow
	t.assert_equal("DSP / 机电规程四条均按原文顺序引用", ["article_1", "article_2", "article_3", "article_4"],
		_inline_clause_ids(department))
	workspace.queue_free()
	await tree.process_frame


func _inline_clause_ids(window: DocumentWindow) -> Array[String]:
	var ids: Array[String] = []
	for child in window.body.get_children():
		if child is HSeparator:
			break
		if child is DocumentFieldControl:
			ids.append(child.button.get_meta("review_ref").field_id)
	return ids


func _check_document_faces(t: Variant, tree: SceneTree, manager: DemoFlowManager, session: int) -> void:
	var body := VBoxContainer.new()
	t.add_child(body)
	var records: Array[String] = []
	var add_field := func(parent: Control, field: Dictionary, _surface := Color.TRANSPARENT) -> Label:
		records.append(field.field_id)
		var label := Label.new()
		label.text = field.display_value
		parent.add_child(label)
		return label
	var card: Dictionary = manager.get_acquired_document(session, _ref(ROLE)).document
	t.assert_true("DSP / 机电岗位证使用固定比例", Documents.render(body, card, add_field) > 0.0)
	var marker := body.get_node_or_null("DepartmentRoleCertificate/CardFace/DepartmentMark") as TextureRect
	t.assert_true("DSP / 岗位证不显示后勤标志", marker != null and not marker.visible)
	t.assert_equal("DSP / 岗位证五条可引用字段", 5, records.size())
	records.clear()
	var order: Dictionary = manager.get_acquired_document(session, _ref(ORDER)).document
	t.assert_true("DSP / #114 使用固定比例", Documents.render(body, order, add_field) > 0.0)
	t.assert_true("DSP / #114 八条可引用字段", records.size() == 8
		and "destination" in records and "maintenance_task" in records)
	var duty: Dictionary = manager.get_acquired_document(session, _ref(DUTY)).document
	var previous := body.get_child_count()
	Documents.render(body, duty, add_field)
	var toggle := body.get_child(body.get_child_count() - 2) as Button
	var history := body.get_child(body.get_child_count() - 1) as VBoxContainer
	t.assert_true("DSP / W 任务历史独立且默认折叠",
		body.get_child_count() > previous and toggle.text == "展开任务历史" and not history.visible)
	toggle.pressed.emit()
	t.assert_true("DSP / 历史可展开且时间边界仍为交互字段", history.visible
		and "no_recorded_reassignment" in records)
	var regulation := ContentRegistry.get_document_definition("DSP-208-041", _ref("ME-OP-04"))
	var article: Dictionary = regulation.snapshot().fields.article_2
	var clause := DocumentFieldControl.new()
	clause.configure(Documents.text_label(article.display_value), _ref("ME-OP-04", "article_2"))
	body.add_child(clause)
	t.assert_equal("DSP / 多行规程悬停只显示引用提示", "引用为证据", clause.button.tooltip_text)
	var start := body.get_child_count()
	var operator_rule: Dictionary = manager.get_acquired_document(session, _ref("OP-STD-01")).document
	Documents.render(body, operator_rule, add_field)
	var sections: Array[String] = []
	var clause_occurrences := 0
	for child: Label in body.get_children().slice(start):
		sections.append(child.get_meta("regulation_section", ""))
		clause_occurrences += child.text.count("3.4 当次工作与受限区域通行授权")
	var position := sections.find("3.4")
	t.assert_true("DSP / 3.4 原位可引用且正文只显示一次",
		position > 0 and position + 1 < sections.size()
		and sections[position - 1] == "3.3" and sections[position + 1] == "3.5"
		and clause_occurrences == 1 and records.count("clause_3_4") == 1)
	body.queue_free()
	await tree.process_frame


func _order_receipts(manager: DemoFlowManager, session: int) -> int:
	var count := 0
	for event: Dictionary in manager.get_document_events(session):
		if event.route == "passenger" and _ref(ORDER) in event.document_refs:
			count += 1
	return count


func _travel(t: Variant, manager: DemoFlowManager, destination: String) -> void:
	t.assert_true("DSP / 允许前往 " + destination, manager.request_travel_to_floor(destination).succeeded)
	if manager.is_elevator_moving():
		await manager.elevator_movement_completed
	t.assert_equal("DSP / 实际到站 " + destination, destination, manager.get_current_floor())


func _finish_route(t: Variant, manager: DemoFlowManager, adapter: DialogueManagerAdapter,
		destination: String, title: String) -> void:
	await _travel(t, manager, destination)
	t.assert_true("DSP / 停靠尚未结单", manager.has_active_dispatch())
	t.assert_true("DSP / 目的地允许开门 " + destination, manager.request_open_cabin_door().succeeded)
	await _present(t, manager, adapter, title)
	t.assert_true("DSP / 开始实际离舱动作", manager.request_finish_dropoff_feedback().succeeded)
	var action := manager.dispatch_lifecycle.get_active_state().pending_disembark.duplicate()
	t.assert_true("DSP / 接受同一会话的离舱回执", manager.resolve_disembark(action, true))
	t.assert_true("DSP / 离舱后仍待关门结单", manager.has_active_dispatch())
	t.assert_true("DSP / 关门结单", manager.request_close_cabin_door().succeeded)
	var results := manager.shift_runner.get_completed_results()
	t.assert_equal("DSP / 完成结果按实际离舱层", StringName(destination), results.back().destination_floor_id)


func _real_console_route(t: Variant, tree: SceneTree) -> void:
	var scene := MAIN.instantiate()
	var manager := scene.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	manager.movement_duration_seconds = 0.01
	scene.get_node("值守入口").sit_up_duration = 0.01
	var stage := scene.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	stage.boarding_to_threshold_duration = 0.01
	stage.boarding_to_cabin_duration = 0.01
	stage.disembark_to_threshold_duration = 0.01
	stage.disembark_to_outside_duration = 0.01
	stage.disembark_to_exit_duration = 0.01
	t.add_child(scene)
	await scene.get_node("值守入口").start_duty()
	var router := scene.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var console := router.get_main_interface()
	var right := router.get_right_interface()
	var left := router.get_left_interface()
	var inside := MonitorStageController3D.PassengerPresentationState.CABIN
	var exited := MonitorStageController3D.PassengerPresentationState.EXITED
	await _right_route(t, manager, right, "208")
	var archive := ContentRegistry.query_floor_archive("208", manager.get_active_dispatch())
	var global := ContentRegistry.query_floor_archive("208", null)
	t.assert_true("DSP / 208 只在本单看到独立环控异常",
		"近两日新风压差偏低" in archive.document.fields.current_status_note.display_value
		and "近两日新风压差偏低" not in global.document.fields.current_status_note.display_value)
	console.request_open_door()
	await _finish_door(stage, tree)
	t.assert_equal("DSP / 正式舱体实际登舱", inside, stage.get_passenger_presentation_state())
	var passenger := stage.get_current_passenger_visual()
	var sprite := passenger.get_node(passenger.sprite_path) as Sprite3D
	var profile := passenger.get_current_profile()
	t.assert_true("DSP / 当前乘客挂载梁永革透明图像",
		profile != null and profile.passenger_id == &"P-02-114809"
		and sprite.texture == profile.texture
		and sprite.texture.resource_path == "res://assets/art/passengers/p-02-114809.png")
	if sprite.texture != null:
		var height := sprite.texture.get_height() * sprite.pixel_size * sprite.scale.y
		t.assert_true("DSP / 像素图保持比例、脚底贴地并用最近邻采样",
			sprite.texture.get_size() == Vector2(40, 112)
			and sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST
			and is_equal_approx(sprite.scale.x, sprite.scale.y)
			and absf(height - 1.4) < 0.002 and absf(sprite.position.y - height / 2.0) < 0.002)
	console.request_close_door()
	await _finish_door(stage, tree)
	left.show_passenger_record()
	left.show_passenger_record()
	for frame in 4:
		await tree.process_frame
	t.assert_true("DSP / 左台先显示当前任务和历史展开提示",
		"继续下滚展开任务历史" in left.terminal_content_label.text)
	for step in 12:
		left.scroll_current_content(1)
		await tree.process_frame
	t.assert_true("DSP / 左台已有滚轮可以展开历史",
		"任务历史" in left.terminal_content_label.text
		and "继续下滚展开任务历史" not in left.terminal_content_label.text)
	await _right_route(t, manager, right, "214")
	console.request_open_door()
	await _finish_door(stage, tree)
	t.assert_true("DSP / 无关层正常开门、拒绝且乘客仍在舱",
		manager.is_cabin_door_open() and manager.is_passenger_onboard()
		and stage.get_passenger_presentation_state() == inside
		and manager.get_case_phase() == DispatchPhase.ARRIVED_AT_DESTINATION
		and manager.dispatch_lifecycle.get_active_state().pending_disembark.is_empty())
	for frame in 10:
		await tree.process_frame
	t.assert_true("DSP / 拒绝对白进入主台真实事件", not _find_event(manager, "refuse").is_empty())
	console.request_close_door()
	await _finish_door(stage, tree)
	t.assert_true("DSP / 拒绝后关门保持本单", manager.has_active_dispatch() and not manager.is_cabin_door_open())
	await _right_route(t, manager, right, "228")
	console.request_open_door()
	await _finish_door(stage, tree)
	t.assert_equal("DSP / 完全不核验可物理离舱", exited, stage.get_passenger_presentation_state())
	t.assert_true("DSP / 未揭穿使用 228 首段离舱对白", not _find_event(manager, "exit_228").is_empty())
	console.request_close_door()
	await _finish_door(stage, tree)
	var results := manager.shift_runner.get_completed_results()
	t.assert_true("DSP / 实际 228 关门结单且符合申报",
		results.size() == 1 and results[0].pickup_floor_id == &"208" and results[0].matches_requested_destination
		and results[0].destination_floor_id == &"228" and results[0].answered_reviews.is_empty())
	scene.queue_free()
	await tree.process_frame


func _right_route(t: Variant, manager: DemoFlowManager, right: DestinationControlInterface,
		destination: String) -> void:
	right.clear_destination_input()
	for digit in destination:
		right.append_destination_digit(digit)
	right.request_submit_destination()
	if manager.is_elevator_moving():
		await manager.elevator_movement_completed
	t.assert_equal("DSP / 真实右台执行 " + destination, destination, manager.get_current_floor())


func _finish_door(stage: MonitorStageController3D, tree: SceneTree) -> void:
	var player := stage.get_door_visual().get_animation_player()
	if player.is_playing():
		player.advance(2.0)
	for frame in 120:
		await tree.process_frame
		if not stage.is_presentation_busy():
			return


func _ref(id: String, field := "") -> Dictionary:
	var ref := {"document_id": id, "version": 1}
	if not field.is_empty():
		ref.field_id = field
	return ref
