# 脚本中文名：判定盒基类（新版）
# 脚本类型：Logic
# 脚本作用：为所属对象提供持续线索的采样位置和有效强度。
# 创建者：Maluxiye

class_name BDetectionArea
extends BSensorBox

## 可选的采样原点，未指定时使用盒子位置。
@export var source: Node3D
## 基础输出倍率，零表示无信号。
@export_range(0, 10, 0.01, "or_greater") var base_strength := 1.0


func origin() -> Vector3:
	return source.global_position if is_instance_valid(source) and source.is_inside_tree() else global_position


func points() -> Array[Vector3]:
	return [origin()]


func channel_power() -> float:
	return base_strength


func effective_strength() -> float:
	return BStrengthRule.scaled(channel_power(), factor())
