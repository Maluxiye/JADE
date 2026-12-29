# 脚本中文名：隐藏点布局
# 脚本类型：Logic
# 脚本作用：保留本关选定的点位和类型，按房间实例生成或清理隐藏点。
# 创建者：Maluxiye

class_name BHidingLayout
extends RefCounted

## 按点位编号保存类型，不持有已卸载房间中的候选节点。
var _choices: Dictionary[StringName, BHidingType] = {}
## 按相同编号保存抽取时相对房间根节点的变换。
var _transforms: Dictionary[StringName, Transform3D] = {}
## 本次房间加载生成的交互实例。
var _spots: Array[BHidingSpot] = []


func add(point: BHidingCandidate, kind: BHidingType) -> void:
	if kind == null or _choices.has(point.point_id):
		return
	_choices[point.point_id] = kind
	_transforms[point.point_id] = point.get_parent().transform * point.transform


func spawn(room: BRoom) -> void:
	clear_instances()
	for id in _choices:
		# 每次加载创建新实例，复用开局抽定的类型与变换。
		var spot := _choices[id].create_spot()
		if spot == null:
			push_error("隐藏点 [%s] 实例化失败。" % id)
			continue
		spot.name = "HidingSpot_" + id
		spot.transform = _transforms[id]
		room.add_child(spot)
		_spots.append(spot)


func clear_instances() -> void:
	for spot in _spots:
		if is_instance_valid(spot):
			spot.force_exit()
			if spot.is_inside_tree():
				spot.get_parent().remove_child(spot)
			spot.queue_free()
	_spots.clear()
