class_name InteractionHotspot3D
extends Area3D


# 热点只描述“玩家碰到了什么”，具体业务动作由操作舱交互控制器统一转发。
@export var action_id: StringName = &""
@export var prompt_text: String = ""
@export var station_id: StringName = &"main_console"
@export var interaction_enabled: bool = true
@export_node_path("Node3D") var hover_visual_path: NodePath
@export var hover_mesh_paths: Array[NodePath]
@export var hover_overlay: Material

var _is_hovered: bool = false
var _hover_requested: bool = false
var _hover_visual_enabled: bool = true
var _hover_visual: Node3D
var _rest_overlays: Dictionary[GeometryInstance3D, Material] = {}


func _ready() -> void:
	# 高亮是可选表现层；没有绑定时，热点的检测与动作仍可独立工作。
	if not hover_visual_path.is_empty():
		_hover_visual = get_node_or_null(hover_visual_path) as Node3D
	if _hover_visual != null:
		_hover_visual.visible = false
	if hover_overlay != null:
		for path in hover_mesh_paths:
			var mesh := get_node_or_null(path) as GeometryInstance3D
			if mesh != null:
				_rest_overlays[mesh] = mesh.material_overlay


func _exit_tree() -> void:
	# 热点离开场景时收起高亮，避免重新挂载后保留旧的悬停状态。
	if is_instance_valid(_hover_visual):
		_hover_visual.visible = false
	_is_hovered = false
	_hover_requested = false
	_hover_visual_enabled = true
	_set_mesh_highlight(false)
	_rest_overlays.clear()


func can_interact() -> bool:
	return interaction_enabled and not action_id.is_empty()


func get_action_id() -> StringName:
	return action_id


func get_prompt_text() -> String:
	return prompt_text


func get_station_id() -> StringName:
	return station_id


func set_hovered(hovered: bool) -> void:
	_hover_requested = hovered
	_refresh_hover_visual()


func set_hover_visual_enabled(enabled: bool) -> void:
	# 只压制表现，保留鼠标/手柄悬停意图与热点业务可用性。
	_hover_visual_enabled = enabled
	_refresh_hover_visual()


func _refresh_hover_visual() -> void:
	# 动画回位后按当前悬停意图恢复；相同状态不会重复写 visible。
	var should_show_hover: bool = _hover_requested and interaction_enabled \
			and _hover_visual_enabled
	if _is_hovered == should_show_hover:
		return
	_is_hovered = should_show_hover
	if is_instance_valid(_hover_visual):
		_hover_visual.visible = _is_hovered
	_set_mesh_highlight(_is_hovered)


func _set_mesh_highlight(show_hover: bool) -> void:
	for mesh in _rest_overlays:
		if is_instance_valid(mesh):
			mesh.material_overlay = hover_overlay if show_hover else _rest_overlays[mesh]
