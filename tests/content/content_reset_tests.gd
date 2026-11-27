extends RefCounted
## 无派单夹具的正式空舱基线，验证初始楼层、目录和真实右台接线。

const MAIN := preload("res://scenes/main/main_3d.tscn")
const RETIRED := ["209", "217", "225", "230"]
const CROSS_ZONE := ["104", "115", "128", "305", "312", "324"]
const SERVICE_LIMIT := "超出当前井道服务区段。"

func run(t: Variant, tree: SceneTree) -> void:
	var ids: Array[String] = []
	for floor_data in ContentRegistry.get_all_floors():
		ids.append(String(floor_data.floor_id))
	var demo_floors: Array[String] = []
	for number in range(201, 233):
		var id := str(number)
		if id not in RETIRED:
			demo_floors.append(id)
	demo_floors.append_array(CROSS_ZONE)
	t.assert_equal("空舱基线 / 3 个既有楼层和 V1.1 的 34 个登记楼层",
		["318", "001", "002"] + demo_floors, ids)
	t.assert_equal("正式内容 / 首位乘客", &"P-02-114809",
		ContentRegistry.get_all_passenger_definitions()[0].passenger_id)
	t.assert_equal("正式内容 / 首单", &"DSP-208-041",
		ContentRegistry.get_all_dispatch_definitions()[0].dispatch_id)
	t.assert_equal("正式内容 / 唯一值班", 1, ContentRegistry.get_all_shift_definitions().size())
	var main := MAIN.instantiate()
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	manager.movement_duration_seconds = 0.01
	t.add_child(main)
	t.assert_false("正式入口 / 休息菜单不提前派单", manager.has_active_dispatch())
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	t.assert_true("正式入口 / 休息时未挂载人物 Profile", stage.get_current_passenger_visual().get_current_profile() == null)
	await main.get_node("值守入口").start_duty()
	var dispatch := manager.get_active_dispatch()
	t.assert_equal("正式入口 / 开始值守接入 DSP-208-041", &"DSP-208-041",
		dispatch.dispatch_id if dispatch != null else &"")
	manager.finish_shift()
	for n in range(8):
		await tree.process_frame
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var destination := router.get_right_interface()
	var console := router.get_main_interface()
	t.assert_equal("空舱基线 / 初始318", "318", manager.get_current_floor())
	t.assert_equal("空舱基线 / 初始视觉318", &"318", stage.get_current_floor_visual_id())
	t.assert_equal("空舱基线 / 空闲而非假结算", DispatchPhase.SHIFT_IDLE, manager.get_case_phase())
	t.assert_false("空舱基线 / 无活动派单", manager.has_active_dispatch())
	t.assert_true("空舱基线 / 通讯浮窗已移出运行树", main.find_child("FloatingCommUI", true, false) == null)
	t.assert_false("空舱基线 / 无乘客", manager.is_passenger_onboard())
	t.assert_false("空舱基线 / 乘客视觉隐藏", stage.get_current_passenger_visual().visible)
	t.assert_true("空舱基线 / 楼层书节点已移除", main.find_child("楼层导引书", true, false) == null)
	t.assert_equal("空舱基线 / 固定台五个屏面视口和独立对白视口", 6, main.find_children("*", "SubViewport", true, false).size())
	var camera := console.get_current_camera_index()
	console.request_select_camera(1 - camera)
	t.assert_equal("空舱基线 / CAM可切换", 1 - camera, console.get_current_camera_index())
	t.assert_true("空舱基线 / 开门", manager.request_open_cabin_door().succeeded)
	t.assert_false("空舱基线 / 开门不运行", manager.request_travel_to_floor("001").succeeded)
	t.assert_true("空舱基线 / 关门", manager.request_close_cabin_door().succeeded)
	var right := main.find_child("右台展示绑定", true, false) as RightConsolePresentation3D
	_check_demo_floor_queries(t, destination, right, demo_floors)

	var floor_slice := stage.get_current_floor_slice()
	var wall_number := stage.get_node(stage.floor_label_path) as Label3D
	var original_textures := {}
	for layer_id in floor_slice.get_supported_layer_ids():
		var material := floor_slice.get_layer_node(layer_id).get_active_material(0) as BaseMaterial3D
		original_textures[layer_id] = material.albedo_texture
	for id: String in ["001", "002", "206", "318"]:
		_input_floor(destination, id)
		t.assert_equal("空舱基线 / 自动查询保留编号 " + id, id, destination.get_destination_presentation().query_floor)
		destination.request_submit_destination()
		t.assert_true("空舱基线 / 已启动 " + id, manager.is_elevator_moving())
		t.assert_false("空舱基线 / 行驶中拒绝开门", manager.request_open_cabin_door().succeeded)
		if manager.is_elevator_moving():
			await manager.elevator_movement_completed
		t.assert_equal("空舱基线 / 实际抵达 " + id, id, manager.get_current_floor())
		t.assert_equal("空舱基线 / 到站视觉 " + id, StringName(id), stage.get_current_floor_visual_id())
		t.assert_equal("空舱基线 / 墙面编号显示实际楼层 " + id, id, wall_number.text)
		for layer_id in original_textures:
			var material := floor_slice.get_layer_node(layer_id).get_active_material(0) as BaseMaterial3D
			t.assert_equal("空舱基线 / 到站继续使用 318 纹理 %s / %s" % [id, layer_id],
				original_textures[layer_id], material.albedo_texture)
	t.assert_false("空舱基线 / 旧楼层不再登记", ContentRegistry.has_floor("900"))
	t.assert_false("空舱基线 / 未登记楼层拒绝", manager.request_travel_to_floor("900").succeeded)
	var label := right.get_node_or_null(right.information_label_path) as Label
	t.assert_true("空舱基线 / 实际右台摘要无旧关联评估",
			label != null and "关联度" not in label.text and "稳定度" not in label.text)
	t.assert_true("空舱基线 / 行驶音效组件保留", main.find_child("电梯运行音效", true, false) is ElevatorMovementAudio)
	main.queue_free()
	await tree.process_frame


func _check_demo_floor_queries(t: Variant, destination: DestinationControlInterface,
		right: RightConsolePresentation3D, demo_floors: Array[String]) -> void:
	var viewport := right.get_node(right.information_viewport_path) as SubViewport
	var title := right.get_node(right.information_label_path) as Label
	var note_line := right.get_node(right.source_label_path) as Label
	var function_line := viewport.get_node("功能行/值") as Label
	var access_line := viewport.get_node("访问行/值") as Label
	var stop_badge := viewport.get_node("停靠标记/值") as Label
	var locked := {"231": "未验收联锁。", "232": "检修联锁。"}

	for id in demo_floors:
		_input_floor(destination, id)
		var floor := ContentRegistry.get_floor(id)
		var snapshot := destination.get_destination_presentation()
		t.assert_equal("V1.1 / 空舱完整编号自动查询 " + id, "found", snapshot.query_status)
		if floor == null:
			continue
		t.assert_true("V1.1 / 正式摘要接到实体屏 " + id,
			title.text == id + " " + floor.display_name
			and not floor.current_function.is_empty() and function_line.text == floor.current_function
			and not floor.administrative_access_conditions.is_empty()
			and access_line.text == floor.administrative_access_conditions
			and not floor.current_status_note.is_empty() and floor.current_status_note in note_line.text)
		var reason: String = SERVICE_LIMIT if id in CROSS_ZONE else locked.get(id, "")
		t.assert_equal("V1.1 / 物理停靠标记 " + id,
			"支持停靠" if reason.is_empty() else "不支持停靠", stop_badge.text)
		if not reason.is_empty():
			destination.request_submit_destination()
			t.assert_equal("V1.1 / 执行拨杆反馈联锁原因 " + id, reason,
				destination.get_destination_presentation().feedback)
			t.assert_false("V1.1 / 联锁未启动行驶 " + id, destination.demo_flow_manager.is_elevator_moving())

	for id: String in RETIRED:
		_input_floor(destination, id)
		t.assert_equal("V1.1 / 注销编号没有可查档案 " + id, "unknown",
			destination.get_destination_presentation().query_status)
		t.assert_equal("V1.1 / 注销编号查询反馈 " + id, "无有效楼层编码。", title.text)
		destination.request_submit_destination()
		t.assert_equal("V1.1 / 注销编号发车反馈 " + id, "无有效楼层编码。",
			destination.get_destination_presentation().feedback)
		t.assert_false("V1.1 / 注销编号未启动行驶 " + id, destination.demo_flow_manager.is_elevator_moving())


func _input_floor(destination: DestinationControlInterface, id: String) -> void:
	destination.clear_destination_input()
	for digit in id:
		destination.append_destination_digit(digit)
