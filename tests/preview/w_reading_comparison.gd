extends Node
## 同一真实操作舱、同一收件和调阅接口，各启动一次对比阅读效果。

const Fixture := preload("res://tests/fixtures/runtime/test_content_baseline.gd")
const Docs := preload("res://tests/fixtures/runtime/test_content_baseline_documents.gd")
const ReadingDocs := preload("res://tests/fixtures/runtime/test_w_reading_documents.gd")
const ReadingStyle := preload("res://tests/preview/w_reading_document_style.gd")
const DocumentLayout := preload("res://tests/preview/w_document_layout.gd")

@export var show_before := false
@export var layout_prototype := false
@export var role_card_preview := false

var _fixture := Fixture.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_start.call_deferred(show_before, "--manual" in args)


func _start(before: bool, manual: bool) -> void:
	var main := _fixture.prepare_scene(true)
	if not before:
		ReadingDocs.apply(ContentRegistry.get_dispatch(String(Fixture.CASE_B)).documents)
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	# 先让操作舱完成延迟接线和显示设置，再启动坐起及登舱动画。
	await get_tree().process_frame
	var terminal := main.find_child("核验终端", true, false) as VerificationTerminal3D
	if not before:
		terminal.workspace.desk.child_entered_tree.connect(_style_window.call_deferred)
	await _fixture.start(main, true)
	if not manual:
		await _open_reading_pair(main, terminal)
	var variant := "LAYOUT" if layout_prototype else ("BEFORE" if before else "AFTER")
	if role_card_preview:
		variant = "ROLE CARD"
	print("W READING PREVIEW READY / %s / %s" % [variant, "703" if manual else "PAIR"])


func _style_window(child: Node) -> void:
	if is_instance_valid(child) and child is DocumentWindow:
		if layout_prototype and DocumentLayout.apply(child):
			return
		ReadingStyle.apply(child)


func _open_reading_pair(main: Node, terminal: VerificationTerminal3D) -> void:
	var stage := main.find_child("监控测试摄影棚", true, false) as MonitorStageController3D
	var router := main.find_child("操作台界面层", true, false) as CabinInterfaceRouter3D
	var console := router.get_main_interface()
	var manager := main.get_node("游戏运行层/演示流程管理器") as DemoFlowManager
	console.request_open_door()
	await stage.passenger_boarded
	console.request_close_door()
	await stage.door_presentation_closed
	var session := manager.get_document_session_id()
	var order_ref := {"document_id": Docs.ORDER_DOC, "version": 1}
	if role_card_preview:
		terminal.workspace.open_document({"document_id": Docs.ROLE, "version": 1})
		terminal.workspace.open_document(order_ref)
		terminal.set_open(true)
		terminal.workspace.arrange_windows()
		await terminal.slide_finished
		return
	terminal.workspace.open_document(order_ref)
	if layout_prototype:
		terminal.workspace.open_document({"document_id": Docs.ROLE, "version": 1})
		terminal.set_open(true)
		terminal.workspace.arrange_windows()
		return
	for record in manager.query_current_passenger_archive(session):
		if record.document_id != Docs.DUTY:
			continue
		# 快捷预览沿左台业务入口取得当班记录。手动模式保留实体按键流程。
		var result := manager.retrieve_passenger_archive_document(session, &"w-reading:left", record)
		if not result.succeeded:
			push_error("阅读对照预览无法调阅当班记录：%s" % result.code)
			return
		terminal.open_left_archive_document(session, {"document_id": record.document_id, "version": record.version})
		terminal.workspace.arrange_windows()
		return
	push_error("阅读对照预览缺少当班记录。")


func _exit_tree() -> void:
	_fixture.restore()
