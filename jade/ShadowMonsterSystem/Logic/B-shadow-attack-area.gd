# 脚本中文名：影子怪物攻击区域
# 脚本类型：Logic
# 脚本作用：分别检查起手距离与出手瞬间玩家受击盒的实际覆盖。
# 创建者：Maluxiye

class_name BShadowAttackArea
extends Area3D

## 两个角色中心的起手距离上限（米）。
@export_range(0.8, 5.0, 0.05) var attack_range := 1.5
## 独立于身体阻挡的球形攻击范围。
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	# 逐实例创建攻击球，避免调节某只怪物时影响其他实例。
	var sphere := SphereShape3D.new()
	sphere.radius = attack_range
	_shape.shape = sphere


func in_range(target: BPlayer) -> bool:
	return global_position.distance_to(target.hurt_box.global_position) <= attack_range


func covers(target: BPlayer) -> bool:
	# 同帧移动或入桶后，物理服务器的重叠列表可能尚未刷新。
	var hurt := target.hurt_box
	if not in_range(target) or not hurt.monitorable or _shape.disabled:
		return false
	# 只查询受击层，排除同范围内其他目标。
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		if result.collider == hurt:
			return true
	return false
