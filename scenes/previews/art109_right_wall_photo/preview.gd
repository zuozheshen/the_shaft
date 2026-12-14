extends Node

@export var photo_wall: PackedScene

@onready var original_wall: Node3D = $"../三维操作舱/灰盒环境/装配结构V3/四壁与天花装配/独立墙板视觉V2/右舱壁蓝灰钢板"


func _ready() -> void:
	# 仅在本预览中替换旧右墙的静态视觉。
	var preview := photo_wall.instantiate() as Node3D
	preview.name = &"右舱壁摄影预览"
	preview.transform = original_wall.transform
	original_wall.get_parent().add_child(preview)
	original_wall.hide()