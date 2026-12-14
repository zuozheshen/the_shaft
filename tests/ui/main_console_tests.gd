extends RefCounted

const TestContent := preload("res://tests/fixtures/runtime/test_content.gd")
## 使用正式 main_3d 接线和无剧情 Dialogue 夹具；只在测试实例中缩短动画等待。

const MAIN := preload("res://scenes/main/main_3d.tscn")
const ConsoleButtonVisualScript := preload("res://scripts/presentation/console_button_visual_3d.gd")


func run(t: Variant, tree: SceneTree) -> void:
	var main := MAIN.instantiate()
	TestContent.prepare_scene(main)
	var cabin := main.get_node("三维操作舱") as CabinViewController3D
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	manager.movement_duration_seconds = 0.01
	cabin.turn_duration = 0.05
	stage.boarding_to_threshold_duration = 0.01
	stage.boarding_to_cabin_duration = 0.01
	stage.disembark_to_threshold_duration = 0.01
	stage.disembark_to_outside_duration = 0.01
	stage.disembark_to_exit_duration = 0.01
	t.add_child(main)
	await main.get_node("值守入口").start_duty()
	await _frames(tree)
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var console := router.get_main_interface()
	var presentation := main.find_child("主台展示绑定", true, false) as MainConsolePresentation3D
	var interaction := main.find_child("交互控制器", true, false) as CabinInteractionController3D
	var viewport := cabin.get_node("监控渲染系统/监控视口") as SubViewport
	var camera := viewport.get_node("监控摄像机") as Camera3D
	var screen := presentation.get_node(presentation.screen_mesh_path) as MeshInstance3D
	var comm_light := presentation.get_node(presentation.comm_light_path) as Node3D
	var fault := presentation.get_node(presentation.fault_light_path) as Node3D
	var status := presentation.get_node(presentation.status_label_path) as Label
	var status_viewport := presentation.get_node(presentation.status_subviewport_path) as SubViewport
	var status_screen := presentation.get_node(presentation.status_mesh_path) as MeshInstance3D
	t.assert_equal("主台 / 唯一 ConsoleInterface", 1, main.find_children("ConsoleInterface", "", true, false).size())
	t.assert_equal("主台 / 唯一 DialogueManagerAdapter", 1, main.find_children("DialogueManagerAdapter", "", true, false).size())
	t.assert_equal("主台 / 原监控实际 320x240", Vector2i(320, 240), viewport.size)
	t.assert_equal("主台 / 原监控保持纵向视野", Camera3D.KEEP_HEIGHT, camera.keep_aspect)
	t.assert_equal("主台 / 原监控复用正式 World3D", cabin.get_viewport().world_3d, viewport.world_3d)
	var screen_size := (screen.mesh as QuadMesh).size
	t.assert_true("主台 / 动态 Quad 保持 4:3", is_equal_approx(screen_size.x / screen_size.y, 4.0 / 3.0))
	t.assert_equal("主台 / CASE 实际 512x64", Vector2i(512, 64), status_viewport.size)
	t.assert_true("主台 / CASE 禁用 3D 且无摄像机", status_viewport.disable_3d
			and status_viewport.find_children("*", "Camera3D", true, false).is_empty())
	t.assert_equal("主台 / CASE 独立纹理进入实际屏面", status_viewport.get_texture(),
			(status_screen.material_override as StandardMaterial3D).albedo_texture)
	t.assert_equal("主台 / CASE 发光仍采样状态视口",
			status_viewport.get_texture(),
			(status_screen.material_override as StandardMaterial3D).emission_texture)
	var status_size := (status_screen.mesh as QuadMesh).size
	t.assert_true("主台 / CASE 保持字形比例", is_equal_approx(status_size.x / status_size.y, 8.0))
	t.assert_equal("主台 / 监控只有原摄像机", 1, viewport.find_children("*", "Camera3D", true, false).size())
	t.assert_equal("主台 / Mesh 直接使用原 ViewportTexture", viewport.get_texture(),
			(screen.material_override as ShaderMaterial).get_shader_parameter("feed_texture"))
	var dialogue := presentation.get_node(presentation.dialogue_overlay_path) as SubViewport
	t.assert_true("主台 / 监控、CASE、对白继续各用自己的视口",
			viewport != status_viewport and viewport != dialogue and status_viewport != dialogue)
	t.assert_true("主台 / 对白视口透明、纯 2D 且不接收输入",
		dialogue.transparent_bg and dialogue.disable_3d and dialogue.gui_disable_input)
	t.assert_equal("主台 / 对白使用同一屏面的独立纹理", dialogue.get_texture(),
		(screen.material_override as ShaderMaterial).get_shader_parameter("dialogue_texture"))
	t.assert_false("主台 / 旧大面板已移除", console.has_node("ConsoleLayout"))
	t.assert_true("主台 / 初始通讯与故障灯熄灭", not comm_light.visible and not fault.visible)
	t.assert_equal("主台 / 状态条复用展示数据", console.get_case_phase_display_text(), status.text)
	# 全部真实派单阶段都经过同一展示信号，测量实际字体，不缩改文案。
	for dispatch: DispatchDefinition in ContentRegistry.get_all_dispatch_definitions():
		for phase_name: String in dispatch.front_phase_texts:
			var phase_text: Dictionary = dispatch.front_phase_texts[phase_name]
			var content := "%s · %s" % [String(dispatch.dispatch_id).replace("_", " "),
					str(phase_text.get("state", "")).trim_prefix("当前状态：")]
			console.case_phase_display_changed.emit(content)
			t.assert_equal("CASE / 实际 Label 接收 " + String(dispatch.dispatch_id) + " " + phase_name,
					content, status.text)
			_assert_status_layout(t, status, status_viewport, phase_name)
	console.case_phase_display_changed.emit(console.get_case_phase_display_text())
	console.case_phase_display_changed.connect(func(text: String) -> void:
		t.assert_equal("CASE / 三单真实刷新进入实际 Label", text, status.text)
		_assert_status_layout(t, status, status_viewport, text)
	)
	var microphone := main.find_child("麦克风装饰根", true, false) as Node3D
	var surface_root := main.find_child("斜台面新增控件根", true, false) as Node3D
	t.assert_true("主台 / 新增控件根精确复用 MIC 斜面 Basis",
			surface_root.transform.basis.is_equal_approx(microphone.transform.basis))
	t.assert_true("主台 / 麦克风整体无独立碰撞", not microphone is Area3D and microphone.find_child("固定调度麦克风") != null)
	t.assert_true("主台 / 无悬浮通讯", main.find_child("FloatingCommUI", true, false) == null)
	var microphone_label := microphone.get_node("设备标识") as Label3D
	t.assert_false("主台 / 大号 MIC 标识不再显示", microphone_label.visible)
	var asset := main.find_child("摄影主台", true, false) as Node3D
	var selector := surface_root.get_node("摄像头切换热点") as InteractionHotspot3D
	var selector_shape := selector.get_node("CollisionShape3D") as CollisionShape3D
	var selector_model := asset.get_node("cam") as Node3D
	var selector_axis := asset.get_node("cam/cam_axis") as Node3D
	var initial_angle := selector_axis.rotation.y
	t.assert_equal("主台 / 摄像头只有一个切换热点", 1,
			cabin.find_children("摄像头切换热点", "Area3D", true, false).size())
	t.assert_equal("主台 / 旋钮使用同一个切换动作", &"toggle_camera", selector.get_action_id())
	t.assert_true("主台 / 旋钮与热点沿同一安装面",
			selector_shape.global_transform.basis.y.is_equal_approx(selector_model.global_transform.basis.y))
	for lamp_name in ["COMM指示灯", "DOOR指示灯", "FAULT指示灯"]:
		var label := surface_root.get_node(lamp_name).find_child("标识", true, false) as Label3D
		t.assert_false("主台 / 原指示灯文字隐藏 " + lamp_name, label.visible)
	await tree.physics_frame
	var player := cabin.get_node("玩家视角/摄像机旋转轴/玩家摄像机") as Camera3D
	var model := asset.get_node("comm") as Node3D
	var actual_excerpt := asset.get_node("excerpt/excerpt_axis/excerpt_cap") as MeshInstance3D
	var excerpt := microphone.get_node("摘录热点") as InteractionHotspot3D
	var excerpt_count := 0
	for candidate: Node in cabin.find_children("*", "Area3D", true, false):
		if candidate is InteractionHotspot3D and candidate.get_action_id() == &"excerpt_current_call":
			excerpt_count += 1
	t.assert_equal("主台 / 只保留一个摘录动作热点", 1, excerpt_count)
	t.assert_false("主台 / 原独立摘录键和铭牌已经移除", surface_root.has_node("摘录热点"))
	var cap_bounds := actual_excerpt.mesh.get_aabb()
	var cap_center := cap_bounds.get_center()
	for off in [-0.28, 0.0, 0.28]:
		var tap := actual_excerpt.to_global(cap_center + Vector3.RIGHT * cap_bounds.size.x * off)
		t.assert_equal("主台 / 摘录实体帽可独立命中 " + str(off), excerpt,
				interaction._raycast_hotspot(player.unproject_position(tap)))
	var base := asset.get_node("comm/comm_base") as MeshInstance3D
	var outside := base.to_global(base.mesh.get_aabb().get_center() + Vector3.LEFT * 0.065)
	t.assert_true("主台 / 麦克风底座不会触发摘录",
			interaction._raycast_hotspot(player.unproject_position(outside)) != excerpt)
	var old_excerpt := surface_root.to_global(Vector3(-1.10, 0, 0.025))
	t.assert_true("主台 / 旧摘录位置不再命中", interaction._raycast_hotspot(
			player.unproject_position(old_excerpt)) != excerpt)
	var feedback := excerpt.get_node("按压反馈") as ConsoleButtonVisualScript
	var axis := feedback.get_node(feedback.press_axis_path) as Node3D
	var model_before := model.global_transform
	_assert_hover(t, excerpt, [actual_excerpt])
	interaction._execute_action(excerpt.get_action_id())
	var press: Tween = feedback._press_tween
	t.assert_true("主台 / 摘录信号触发按压", press != null)
	if press != null:
		press.pause()
		press.custom_step(feedback.press_down_duration)
		t.assert_true("主台 / 摘录信号驱动局部反馈且麦克风静止",
				axis.position.y < 0.0 and model.global_transform.is_equal_approx(model_before))
		press.custom_step(feedback.press_return_duration + 0.01)
	for name in ["摄像头切换热点", "开门热点", "关门热点"]:
		var hotspot := main.find_child(name, true, false) as InteractionHotspot3D
		var shape := hotspot.get_node("CollisionShape3D") as CollisionShape3D
		t.assert_equal("主台 / 实体碰撞可射线命中 " + name, hotspot,
				interaction._raycast_hotspot(player.unproject_position(shape.global_position)))
	_assert_hover(t, selector, [asset.get_node("cam/cam_axis/cam_hub"),
			asset.get_node("cam/cam_axis/cam_lever")])
	_test_button_feedback(t, main, interaction, console, manager)
	var phase := manager.get_case_phase()
	for index in [1, 0]:
		_action(main, interaction, "摄像头切换热点")
		var anchor := cabin.get_node("监控摄影棚定位/监控测试摄影棚/摄像机锚点/" +
				("舱内摄像机锚点" if index == 0 else "门外摄像机锚点")) as Marker3D
		var passenger_anchor := stage.get_node(
				stage.cabin_position_anchor_path if index == 0 else stage.outside_wait_anchor_path
		) as Marker3D
		t.assert_equal("主台 / 实体 CAM 选择 " + str(index), index, console.get_current_camera_index())
		t.assert_true("主台 / 原摄像机跟随机位", camera.global_transform.is_equal_approx(anchor.global_transform))
		t.assert_true("主台 / CAM 平视 " + str(index),
				is_zero_approx(anchor.global_transform.basis.z.y))
		_assert_passenger_framing(t, camera, passenger_anchor.global_position, index)
		if index == 1:
			var door := stage.get_door_visual()
			var door_leaf := door.get_node(
					"门扇根/左门扇动画根/左门扇"
			) as MeshInstance3D
			var door_half_depth := (door_leaf.mesh as BoxMesh).size.z * 0.5
			t.assert_true("主台 / CAM02 位于关闭门扇外侧",
					door.to_local(anchor.global_position).z < -door_half_depth)
		t.assert_equal("主台 / CAM 不改变阶段", phase, manager.get_case_phase())
		t.assert_true("主台 / 实体旋钮转到对应档位 " + str(index),
				is_equal_approx(selector_axis.rotation.y, initial_angle + deg_to_rad(70.0 * index)))
	console.request_select_camera(99)
	t.assert_equal("主台 / 无效机位不改变选择", 0, console.get_current_camera_index())
	t.assert_false("主台 / 无效机位不触发 FAULT", fault.visible)

	# Inspector 的几何布局不能被灯状态和 CAM 切换写回。
	var transform_before := screen.transform.translated(Vector3(0.01, 0.02, 0.0))
	screen.transform = transform_before
	var quad := screen.mesh.duplicate() as QuadMesh
	screen.mesh = quad
	quad.size *= 0.95
	var size_before := quad.size
	_action(main, interaction, "摄像头切换热点")
	t.assert_true("主台 / 状态刷新保留手调 Transform", screen.transform == transform_before)
	t.assert_equal("主台 / 状态刷新保留手调 Mesh", size_before, quad.size)

	var destination := router.get_right_interface()
	var completed: Array[StringName] = []
	manager.dispatch_completed.connect(func(result: DispatchResult) -> void:
		completed.append(result.dispatch_id)
	)
	var door_states: Array[int] = []
	stage.door_presentation_state_changed.connect(func(value: int) -> void:
		door_states.append(value)
		_check_door_light(t, presentation, value)
	)
	_check_door_light(t, presentation, stage.get_door_visual().get_door_state())
	for case_number in range(1, 4):
		if not manager.has_active_dispatch():
			t.assert_true("主台 / 三单不提前结束", false)
			break
		var dispatch := manager.get_active_dispatch()
		t.assert_equal("主台 / 三单顺序", StringName("TEST_CASE_%03d" % case_number), dispatch.dispatch_id)
		await _travel(destination, manager, String(dispatch.pickup_floor_id), tree)
		t.assert_true("主台 / 右台到达接乘点", manager.get_current_floor() == String(dispatch.pickup_floor_id))
		_action(main, interaction, "开门热点")
		var door := stage.get_door_visual()
		t.assert_equal("主台 / 实体开门启动 OPENING", ElevatorDoorVisual3D.DoorPresentationState.OPENING, door.get_door_state())
		var animation := door.get_animation_player()
		var animation_position := animation.current_animation_position
		phase = manager.get_case_phase()
		_action(main, interaction, "摄像头切换热点")
		t.assert_equal("主台 / CAM 不重播门动画", animation_position, animation.current_animation_position)
		t.assert_equal("主台 / CAM 不改登舱阶段", phase, manager.get_case_phase())
		_action(main, interaction, "关门热点")
		t.assert_true("主台 / busy 拒绝有短提示且 FAULT 保持 OFF",
				console.rejection_toast.visible and not fault.visible and manager.is_cabin_door_open())
		animation.advance(2.0)
		var passenger_tween := stage._passenger_movement_tween
		_action(main, interaction, "摄像头切换热点")
		t.assert_equal("主台 / CAM 保留登舱 Tween", passenger_tween, stage._passenger_movement_tween)
		await _settle(stage, tree)
		t.assert_equal("主台 / 乘客完成登舱", MonitorStageController3D.PassengerPresentationState.CABIN,
				stage.get_passenger_presentation_state())
		_action(main, interaction, "关门热点")
		t.assert_equal("主台 / 实体关门启动 CLOSING", ElevatorDoorVisual3D.DoorPresentationState.CLOSING, door.get_door_state())
		await _settle(stage, tree)
		t.assert_true("主台 / 系统判断仍写入左台", not manager.get_system_message_history().is_empty())
		await _travel(destination, manager, String(dispatch.default_destination_floor_id), tree)
		t.assert_equal("主台 / 右台抵达目标", DispatchPhase.ARRIVED_AT_DESTINATION, manager.get_case_phase())
		_action(main, interaction, "开门热点")
		await _frames(tree)
		await _settle(stage, tree)
		t.assert_equal("主台 / 无需对白即可完成送达反馈", DispatchPhase.DROPOFF_WAIT_DOOR_CLOSE, manager.get_case_phase())
		t.assert_equal("主台 / 乘客完成离舱", MonitorStageController3D.PassengerPresentationState.EXITED,
				stage.get_passenger_presentation_state())
		_action(main, interaction, "关门热点")
		await _settle(stage, tree)
		t.assert_false("主台 / 三单无虚假 FAULT", fault.visible)
	t.assert_equal("主台 / 三单全部结算", [&"TEST_CASE_001", &"TEST_CASE_002", &"TEST_CASE_003"], completed)
	t.assert_false("主台 / 值班结束", manager.has_active_dispatch())
	t.assert_equal("主台 / 结束后状态条不残留编号", "CASE — · 值班待命", status.text)
	for value in ElevatorDoorVisual3D.DoorPresentationState.values():
		t.assert_true("主台 / 实际门状态覆盖 " + str(value), value in door_states)
	console.toast_timer.timeout.emit()
	t.assert_false("主台 / 短提示到时消失", console.rejection_toast.visible)
	t.assert_false("主台 / 无派单拒绝不触发 FAULT", fault.visible)
	main.queue_free()
	await _frames(tree)
	await _test_visual_replacement(t, tree)


func _assert_status_layout(t: Variant, status: Label, viewport: SubViewport, context: String) -> void:
	var font := status.get_theme_font("font")
	var font_size := status.get_theme_font_size("font_size")
	var text_size := font.get_string_size(status.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	t.assert_true("CASE / 单行不裁切 " + context,
			text_size.x <= status.size.x and font.get_height(font_size) <= status.size.y
			and status.position.x >= 0.0 and status.position.y >= 0.0
			and status.get_rect().end.x <= viewport.size.x
			and status.get_rect().end.y <= viewport.size.y)


func _assert_hover(t: Variant, hotspot: InteractionHotspot3D, meshes: Array) -> void:
	var overlays := []
	for mesh: MeshInstance3D in meshes:
		overlays.append(mesh.material_overlay)
	hotspot.set_hovered(true)
	for mesh: MeshInstance3D in meshes:
		t.assert_equal("高光 / 只贴合实体 " + String(mesh.name), hotspot.hover_overlay, mesh.material_overlay)
	hotspot.set_hover_visual_enabled(false)
	for i in meshes.size():
		t.assert_equal("高光 / 暂时压制恢复原材质", overlays[i], meshes[i].material_overlay)
	hotspot.set_hover_visual_enabled(true)
	for mesh: MeshInstance3D in meshes:
		t.assert_equal("高光 / 恢复当前悬停意图", hotspot.hover_overlay, mesh.material_overlay)
	hotspot.set_hovered(false)
	for i in meshes.size():
		t.assert_equal("高光 / 离开后恢复原材质", overlays[i], meshes[i].material_overlay)


func _test_button_feedback(t: Variant, main: Node,
		interaction: CabinInteractionController3D, console: ConsoleInterface,
		manager: DemoFlowManager) -> void:
	var phase_before := manager.get_case_phase()
	var camera_before := console.get_current_camera_index()
	var player := main.find_child("玩家摄像机", true, false) as Camera3D
	for hotspot_name in ["开门热点", "关门热点"]:
		var hotspot := main.find_child(hotspot_name, true, false) as InteractionHotspot3D
		var button := hotspot.get_node("摄影按钮按压") as ConsoleButtonVisualScript
		var axis := button.get_node(button.press_axis_path) as Node3D
		var frame := axis.get_parent_node_3d()
		var collision := hotspot.get_node("CollisionShape3D") as CollisionShape3D
		var frame_before := frame.global_transform
		var hotspot_before := hotspot.global_transform
		var collision_before := collision.global_transform
		var action_before := hotspot.get_action_id()
		var cap := axis.get_child(0) as MeshInstance3D
		_assert_hover(t, hotspot, [cap])
		var cap_center := cap.to_global(cap.mesh.get_aabb().get_center())
		t.assert_equal("按压 / 实际按钮帽可命中 " + hotspot_name, hotspot,
				interaction._raycast_hotspot(player.unproject_position(cap_center)))
		var rest := axis.position
		button.play_press()
		var press: Tween = button._press_tween
		press.pause()
		press.custom_step(button.press_down_duration)
		t.assert_true("按压 / 只有稳定轴沿局部法线下沉 " + hotspot_name,
				axis.position.y < rest.y and is_equal_approx(axis.position.x, rest.x)
				and is_equal_approx(axis.position.z, rest.z))
		t.assert_true("按压 / 安装框、热点、碰撞及 action 保持不变 " + hotspot_name,
				frame.global_transform.is_equal_approx(frame_before)
				and hotspot.global_transform.is_equal_approx(hotspot_before)
				and collision.global_transform.is_equal_approx(collision_before)
				and hotspot.get_action_id() == action_before)
		button.play_press()
		button.play_press()
		press = button._press_tween
		press.pause()
		press.custom_step(button.press_down_duration + button.press_return_duration + 0.01)
		t.assert_true("按压 / 连续按压无漂移并自动回位 " + hotspot_name,
				axis.position.is_equal_approx(rest))
		t.assert_true("按压 / 视觉调用不改变业务 " + hotspot_name,
				manager.get_case_phase() == phase_before and console.get_current_camera_index() == camera_before)


func _click(viewport: Viewport, position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	viewport.push_input(motion, true)
	for pressed in [true, false]:
		_mouse_button(viewport, position, pressed)


func _mouse_button(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	viewport.push_input(event, true)



func _assert_passenger_framing(t: Variant, camera: Camera3D,
		passenger_position: Vector3, camera_index: int) -> void:
	# 1.47m 覆盖三个 Profile 的最大 Y 缩放及待机起伏；只校验留在画面内，
	# 最终构图和观感仍由 Godot 人工视觉验收决定。
	var frame_size := Vector2(camera.get_viewport().get_visible_rect().size)
	var feet := camera.unproject_position(passenger_position)
	var head := camera.unproject_position(passenger_position + Vector3.UP * 1.47)
	var center := camera.unproject_position(passenger_position + Vector3.UP * 0.74)
	t.assert_true("主台 / CAM 人物完整入画 " + str(camera_index),
			head.y >= 4.0 and feet.y <= frame_size.y - 4.0 and head.y < feet.y)
	t.assert_true("主台 / CAM 人物位于中央附近 " + str(camera_index),
			absf(center.x - frame_size.x * 0.5) <= frame_size.x * 0.1
			and absf(center.y - frame_size.y * 0.5) <= frame_size.y * 0.15)


func _action(main: Node, interaction: CabinInteractionController3D, hotspot_name: String) -> void:
	var hotspot := main.find_child(hotspot_name, true, false) as InteractionHotspot3D
	interaction._execute_action(hotspot.get_action_id())



func _check_door_light(t: Variant, presentation: MainConsolePresentation3D, state: int) -> void:
	var expected := presentation.door_moving_material
	if state == ElevatorDoorVisual3D.DoorPresentationState.CLOSED:
		expected = presentation.door_closed_material
	elif state == ElevatorDoorVisual3D.DoorPresentationState.OPEN:
		expected = presentation.door_open_material
	var lamp := presentation.get_node(presentation.door_light_path) as MeshInstance3D
	t.assert_equal("主台 / DOOR 跟随真实四态 " + str(state), expected, lamp.material_override)


func _travel(destination: DestinationControlInterface, manager: DemoFlowManager,
		floor: String, tree: SceneTree) -> void:
	destination.clear_destination_input()
	for digit: String in floor:
		destination.append_destination_digit(digit)
	destination._submit_destination()
	for frame in 180:
		if not manager.is_elevator_moving():
			break
		await tree.process_frame
	await _frames(tree)


func _settle(stage: MonitorStageController3D, tree: SceneTree) -> void:
	var animation := stage.get_door_visual().get_animation_player()
	if animation.is_playing():
		animation.advance(2.0)
	for frame in 180:
		if not stage.is_door_presentation_busy() and not stage.is_passenger_presentation_busy():
			break
		await tree.process_frame
	await _frames(tree)


func _frames(tree: SceneTree, count: int = 8) -> void:
	for frame in count:
		await tree.process_frame

# 把所有台体/按钮/轴外形换成不同内部结构，证明业务不读取模型子节点。
func _test_visual_replacement(t: Variant, tree: SceneTree) -> void:
	var main := MAIN.instantiate()
	TestContent.prepare_scene(main)
	var mounts := main.find_children("视觉资产", "Node3D", true, false)
	for part_name in ["麦克风视觉", "开门视觉", "关门视觉"]:
		mounts.append(main.find_child(part_name, true, false))
	for mount: Node3D in mounts:
		for child: Node in mount.get_children():
			mount.remove_child(child)
			child.free()
		var replacement := MeshInstance3D.new()
		replacement.name = "不同内部外形"
		replacement.mesh = BoxMesh.new()
		mount.add_child(replacement)
	t.add_child(main)
	await main.get_node("值守入口").start_duty()
	await _frames(tree)
	var cabin := main.get_node("三维操作舱") as CabinViewController3D
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var interaction := main.find_child("交互控制器", true, false) as CabinInteractionController3D
	var console := router.get_main_interface()
	var destination := router.get_right_interface()
	var presentation := main.find_child("主台展示绑定", true, false) as MainConsolePresentation3D
	var viewport := cabin.get_node("监控渲染系统/监控视口") as SubViewport
	t.assert_true("美术解耦 / 三台存在可替换外形", mounts.size() > 15)
	for hotspot: InteractionHotspot3D in main.find_children("*", "Area3D", true, false):
		if hotspot is InteractionHotspot3D:
			t.assert_equal("美术解耦 / 热点碰撞保留 " + str(hotspot.get_action_id()), 1,
					hotspot.find_children("*", "CollisionShape3D", false, false).size())
	interaction._execute_action(&"toggle_camera")
	t.assert_equal("美术解耦 / CAM 命令不依赖内部外形", 1, console.get_current_camera_index())
	interaction._execute_action(&"toggle_camera")
	t.assert_equal("美术解耦 / 单一 CAM 热点可切回", 0, console.get_current_camera_index())
	interaction._execute_action(&"destination_digit_0")
	interaction._execute_action(&"destination_digit_0")
	interaction._execute_action(&"destination_digit_4")
	t.assert_equal("美术解耦 / 数字查询仍保留前导零", "004",
			str(destination.get_destination_presentation().query_floor))
	t.assert_equal("美术解耦 / 动态屏继续使用原视口纹理", viewport.get_texture(),
			(presentation.get_node(presentation.screen_mesh_path).material_override as ShaderMaterial).get_shader_parameter("feed_texture"))
	var wheel := main.find_child("左操作台定位", true, false) as LeftTerminalScreen3D
	var axis := wheel.get_node(wheel.scroll_wheel_visual_path) as Node3D
	var rotation_before := axis.rotation
	wheel.rotate_scroll_wheel(1)
	t.assert_false("美术解耦 / 新滚轮外形由稳定轴驱动", axis.rotation.is_equal_approx(rotation_before))
	var right := main.find_child("右台展示绑定", true, false) as RightConsolePresentation3D
	t.assert_true("美术解耦 / 执行拨杆轴保留", right.get_node(right.lever_pivot_path) is Node3D)
	interaction._execute_action(&"left_passenger_record")
	t.assert_equal("美术解耦 / 左台栏目命令保留", BuildingTerminalInterface.Section.PASSENGER_RECORD,
			router.get_left_interface().get_current_section())
	main.queue_free()
	await _frames(tree)
