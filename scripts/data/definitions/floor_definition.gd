class_name FloorDefinition
extends Resource


## 最小楼层身份；编号保持字符串，测试层 001 的前导零不可丢失。
@export var floor_id: StringName
@export var display_name: String

## 当前档案字段用于右台查询。行政准入只描述进区条件。
@export var current_function: String
@export var current_area: String
@export var administrative_access_conditions: String
@export var current_status_note: String

## 曾用名和历史开发背景供完整档案使用。
@export var former_name: String
@export_multiline var development_background: String

## 静态停靠能力。门、运动和乘客动作由运行时联锁检查。
@export var elevator_accessible: bool = true
@export var elevator_block_reason: String = ""
