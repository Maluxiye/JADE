# 脚本中文名：隐藏候选点
# 脚本类型：Logic
# 脚本作用：提供房间内手摆的生成位置与朝向并抽取可用类型。
# 创建者：Maluxiye

class_name BHidingCandidate
extends Marker3D

## 同一配置下的节点名用作点位编号，复制节点时自动区分。
var point_id: StringName:
	get:
		return name
## 本点允许抽取的隐藏点类型。
@export var types: Array[BHidingType] = []


func is_valid() -> bool:
	if point_id.is_empty() or not transform.is_finite() or not transform.basis.is_conformal() \
			or is_zero_approx(transform.basis.determinant()):
		return false
	return types.any(_usable)


func pick_type(rng: RandomNumberGenerator) -> BHidingType:
	# 排除缺失或无效类型，避免一次无效抽取破坏房间保底。
	var available := types.filter(_usable)
	return null if available.is_empty() else available[rng.randi_range(0, available.size() - 1)]


func _usable(kind: BHidingType) -> bool:
	return kind != null and kind.is_valid()
