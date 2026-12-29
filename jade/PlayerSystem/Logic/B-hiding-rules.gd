# 脚本中文名：玩家躲藏规则
# 脚本类型：Logic
# 脚本作用：统一限制躲藏时的移动、外部交互、观察角度和可用物品。
# 创建者：Maluxiye

class_name BHidingRules
extends Resource

## 相对藏身朝向的左右观察范围，单位为度。
@export var yaw_range := Vector2(-60, 60)
## 相对水平线的俯仰范围，单位为度。
@export var pitch_range := Vector2(-30, 30)
## 躲藏时允许使用的物品编号，默认只允许小型治疗药水。
@export var allowed_items: Array[StringName] = [&"10001"]


func blocked_actions() -> Array[StringName]:
	return [&"move", &"run", &"interact"]


## 输入与返回值均为相对朝向的水平角、俯仰角，单位为弧度。
func clamp_view(angles: Vector2) -> Vector2:
	return Vector2(
		clampf(angles.x, deg_to_rad(yaw_range.x), deg_to_rad(yaw_range.y)),
		clampf(angles.y, deg_to_rad(pitch_range.x), deg_to_rad(pitch_range.y))
	)


func can_use(item_id: StringName) -> bool:
	return item_id in allowed_items
