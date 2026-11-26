class_name FloorVisualProfile
extends Resource


## 楼层视觉独立于业务资料；字符串编号保留 001 的前导零。
@export var floor_id: StringName
@export var display_label: String = ""

@export_group("楼层纹理（原七层＋天花板）")
@export var far_texture: Texture2D
@export var main_texture: Texture2D
@export var mid_left_texture: Texture2D
@export var mid_right_texture: Texture2D
@export var ground_texture: Texture2D
@export var front_left_texture: Texture2D
@export var front_right_texture: Texture2D
## 空值使用共用切片的混凝土顶面；旧楼层资源无需逐份复制。
@export var ceiling_texture: Texture2D

@export_group("楼层显隐")
@export var far_visible: bool = true
@export var main_visible: bool = true
@export var mid_left_visible: bool = true
@export var mid_right_visible: bool = true
@export var ground_visible: bool = true
@export var front_left_visible: bool = true
@export var front_right_visible: bool = true
@export var ceiling_visible: bool = true

@export_group("色调与灯光")
@export var ambient_tint: Color = Color.WHITE
@export_range(0.0, 4.0, 0.05, "or_greater")
var light_energy_multiplier: float = 1.0


var report_warning: Callable = push_warning


func get_safe_light_energy_multiplier() -> float:
	# 资源也可能从文本或代码赋值，不能仅依赖 Inspector 的范围限制。
	if not is_finite(light_energy_multiplier) or light_energy_multiplier < 0.0:
		report_warning.call("楼层视觉 %s 的灯光倍率无效，使用 1.0。" % floor_id)
		return 1.0
	return light_energy_multiplier
