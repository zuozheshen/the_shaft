extends Node
## 手动预览只装配真实 main_3d；F6 是测试驱动，不进入正式输入映射。
const Content := preload("res://tests/fixtures/runtime/test_content.gd")
const Documents := preload("res://tests/fixtures/runtime/test_workspace_documents.gd")
const ContentBaseline := preload("res://tests/fixtures/runtime/test_content_baseline.gd")
var main: Node
var manager: DemoFlowManager
var _baseline: ContentBaseline

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--content-baseline" in args:
		_baseline = ContentBaseline.new()
		_start_content_baseline.call_deferred("--case-b" in args)
		return
	Content.install(ContentRegistry)
	ContentRegistry.get_dispatch("TEST_CASE_001").documents = Documents.definitions()
	main = load("res://scenes/main/main_3d.tscn").instantiate()
	Content.prepare_scene(main)
	manager = main.get_node("游戏运行层/演示流程管理器")
	manager.initial_floor = "612"
	manager.initial_shift = null
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	get_tree().current_scene = main
	await main.get_node("值守入口").start_duty()
	manager.start_dispatch(&"TEST_CASE_001")
	# 真正登舱成功后才提交乘客原子批次；楼层档案经独立右台完成入口取得。
	var boarded := manager.request_open_cabin_door()
	if boarded.succeeded and manager.is_passenger_onboard():
		Documents.submit_initial(manager)
	Documents.acquire_floor(manager)
	var terminal := main.find_child("核验终端", true, false) as VerificationTerminal3D
	terminal.set_open(true)
	await get_tree().process_frame
	var workspace: VerificationWorkspace = terminal.workspace
	for id: String in ["identity", "task", "floor"]:
		workspace.open_document(Documents.ref(id))
	workspace.arrange_windows()
	print("WORKSPACE PREVIEW READY / F6 补交维修任务表 v2")

func _start_content_baseline(case_b_only: bool) -> void:
	main = _baseline.prepare_scene(case_b_only)
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await _baseline.start(main, case_b_only)
	print("CONTENT BASELINE PREVIEW READY / " + ("703 赵明远 → 181" if case_b_only else "402 林秀英 → 901 / 703 赵明远 → 181"))

func _input(event: InputEvent) -> void:
	if _baseline != null:
		return
	if event is InputEventKey and event.keycode == KEY_F6:
		if event.pressed and not event.echo:
			Documents.supplement(manager)
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _baseline != null:
		_baseline.restore()
	else:
		Content.restore(ContentRegistry)
