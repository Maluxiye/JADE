# 脚本中文名：判定盒基类
# 脚本类型：Logic
# 脚本作用：保留空间候选并按当前基础条件和各凭证计算有效强度。
# 创建者：Maluxiye

class_name BDetectionChannel
extends Area3D

## 供接收者筛选判定盒的独立物理层（第 8 层）。
const LAYER := 128

## 此判定盒代表的感知通道。
@export_enum("visual", "breath", "sound", "light") var channel := "breath"
## 行为是否允许产生该线索。
@export var base_enabled := true
## 基础强度，零表示没有线索。
@export_range(0.0, 10.0, 0.05, "or_greater") var base_strength := 1.0
## 按凭证对象保存独立倍率，避免同源申请互相覆盖。
var _factors: Dictionary[BSuppressionToken, float] = {}
## 挂载判定组件的角色或物体。
@onready var target: Node3D = get_parent().get_parent()


func attach(token: BSuppressionToken) -> void:
	_factors[token] = token.multiplier


func detach(token: BSuppressionToken) -> void:
	_factors.erase(token)


func effective_strength() -> float:
	if not base_enabled or not is_inside_tree() or not is_instance_valid(target):
		return 0.0
	# 从最新基础值开始叠乘，解除抑制无需恢复旧值。
	var value := base_strength
	for factor in _factors.values():
		value *= factor
	return value if value > 0.0 and is_finite(value) else 0.0


func sample_position() -> Vector3:
	return global_position
