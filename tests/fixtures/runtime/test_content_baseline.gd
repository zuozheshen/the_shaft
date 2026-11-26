extends RefCounted
## 在进程内装配两单正常接送。真实操作台负责查询、调阅和运输。

const Main := preload("res://scenes/main/main_3d.tscn")
const Content := preload("res://tests/fixtures/runtime/test_content.gd")
const Docs := preload("res://tests/fixtures/runtime/test_content_baseline_documents.gd")
const CASE_A := &"TEST_BASELINE_A"
const CASE_B := Docs.DISPATCH
const RESIDENT := &"TEST_BASELINE_LIN"
const FLOORS := {&"402": "测试居住层", &"901": "测试到访层", &"703": "测试总仓接乘层", &"181": "测试物资接收层"}

var _saved: Dictionary = {}


func prepare_scene(case_b_only: bool) -> Node:
	for key: String in ["_floors_by_id", "_ordered_floors", "_passengers_by_id", "_dispatches_by_id"]:
		var original: Variant = ContentRegistry.get(key)
		_saved[key] = original
		ContentRegistry.set(key, original.duplicate())
	for id: StringName in FLOORS:
		var floor := FloorDefinition.new()
		floor.floor_id = id
		floor.display_name = FLOORS[id]
		ContentRegistry.get("_floors_by_id")[id] = floor
		ContentRegistry.get("_ordered_floors").append(floor)

	var resident := _passenger(RESIDENT, "林秀英", "普通居民。")
	var worker := _passenger(Docs.PERSON, "赵明远", "后勤物资转运员。")
	var case_a := _dispatch(CASE_A, resident.passenger_id, &"402", &"901")
	var case_b := _dispatch(CASE_B, worker.passenger_id, &"703", &"181")
	case_b.documents = Docs.definitions()
	ContentRegistry.get("_dispatches_by_id")[CASE_A] = case_a
	ContentRegistry.get("_dispatches_by_id")[CASE_B] = case_b

	var main := Main.instantiate()
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	manager.initial_shift = null
	manager.initial_floor = "703" if case_b_only else "402"
	var coordinator := main.find_child("监控表现协调器", true, false) as MonitorPresentationCoordinator3D
	for id: StringName in FLOORS:
		var profile := coordinator.fallback_floor_visual_profile.duplicate() as FloorVisualProfile
		profile.floor_id = id
		coordinator.floor_visual_profiles.append(profile)
	for index in 2:
		var profile := Content.profile(index + 1).duplicate() as PassengerVisualProfile
		profile.passenger_id = [RESIDENT, Docs.PERSON][index]
		coordinator.passenger_visual_profiles.append(profile)
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	stage.passenger_boarded.connect(_submit_on_boarding.bind(manager))
	return main


func start(main: Node, case_b_only: bool) -> void:
	await main.get_node("值守入口").start_duty()
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	var terminal := main.find_child("核验终端", true, false) as VerificationTerminal3D
	var port := manager.get_document_workspace_port()
	# 原控件由 has_review_rules 启用。仅在 B 的测试实例打开字段引用，提交仍走真实规则匹配。
	port["has_review_rules"] = func(session: int) -> bool:
		var active := manager.get_active_dispatch()
		return active != null and active.dispatch_id == CASE_B and session == manager.get_document_session_id()
	terminal.set_workspace_port(port)
	manager.start_shift(shift(case_b_only))


func shift(case_b_only: bool) -> ShiftDefinition:
	var definition := ShiftDefinition.new()
	definition.shift_id = &"TEST_CONTENT_BASELINE"
	definition.dispatch_ids = [CASE_A, CASE_B]
	if case_b_only:
		definition.dispatch_ids.pop_front()
	return definition


func restore() -> void:
	for key: String in _saved:
		ContentRegistry.set(key, _saved[key])
	_saved.clear()


func _submit_on_boarding(manager: DemoFlowManager) -> void:
	var dispatch := manager.get_active_dispatch()
	var refs: Array[Dictionary] = []
	for document: DocumentDefinition in dispatch.documents:
		if document.source.kind == &"passenger_upload":
			refs.append({"document_id": String(document.document_id), "version": document.version})
	# 空数组也是首个原子提交事件，无需玩家确认。
	var result := manager.receive_passenger_batch(manager.get_document_session_id(), &"content-baseline:initial", refs)
	if not result.succeeded:
		push_error("内容基准预览：初始提交失败（%s）。" % result.code)


func _passenger(id: StringName, display_name: String, archive: String) -> PassengerDefinition:
	var person := PassengerDefinition.new()
	person.passenger_id = id
	person.system_name = display_name
	person.display_name = display_name
	person.archive_text = archive
	ContentRegistry.get("_passengers_by_id")[id] = person
	return person


func _dispatch(id: StringName, passenger: StringName, pickup: StringName,
		destination: StringName) -> DispatchDefinition:
	var definition := DispatchDefinition.new()
	definition.dispatch_id = id
	definition.passenger_id = passenger
	definition.pickup_floor_id = pickup
	definition.default_destination_floor_id = destination
	for id_key: StringName in [pickup, destination]:
		var relation := DispatchFloorRelation.new()
		relation.floor_id = id_key
		relation.stability_preview = &"stable"
		definition.floor_relations.append(relation)
	for key: String in ContentValidator.PICKUP_DATA_KEYS:
		definition.pickup_data[key] = "测试接送。"
	for phase: String in DispatchPhase.get_all():
		if phase != DispatchPhase.SHIFT_IDLE:
			definition.front_phase_texts[phase] = {"state": "测试接送", "task": "%s → %s" % [pickup, destination]}
	return definition
