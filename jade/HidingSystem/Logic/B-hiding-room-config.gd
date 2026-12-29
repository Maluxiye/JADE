# 脚本中文名：房间隐藏配置
# 脚本类型：Logic
# 脚本作用：校验房间的隐藏点数量范围并筛选不重叠的候选位置。
# 创建者：Maluxiye

class_name BHidingRoomConfig
extends Node3D

## 沿用房间目录中的唯一编号，用于定位配置问题。
var room_id: StringName
## 本房间至少要投放的隐藏点数。
@export_range(1, 100, 1, "or_greater") var min_count := 1
## 本房间投放上限，抽取时还受不同有效点数限制。
@export_range(1, 100, 1, "or_greater") var max_count := 3


func valid_points() -> Array[BHidingCandidate]:
	# 同一位置只参与一次，避免复制候选点后生成重叠方块。
	var points: Array[BHidingCandidate] = []
	# 已纳入抽取的本地坐标。
	var positions: Array[Vector3] = []
	for point in get_children():
		if point is BHidingCandidate and point.is_valid() and not positions.has(point.position):
			points.append(point)
			positions.append(point.position)
	return points


func validate(points: Array[BHidingCandidate] = valid_points()) -> String:
	if min_count < 1 or max_count < min_count:
		return "房间 [%s] 的隐藏点数量范围无效。" % room_id
	if points.size() < min_count:
		return "房间 [%s] 有效隐藏候选点只有 %d 个，至少需要 %d 个。" % [room_id, points.size(), min_count]
	return ""
