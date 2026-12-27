# 脚本中文名：搜索刷新点
# 脚本类型：Logic
# 脚本作用：按房间筛选刷新点、执行保底并创建独立容器。
# 创建者：Maluxiye

class_name BSearchPoint
extends Marker3D

## 常规生成概率，零禁用，一必出。
@export_range(0, 1, 0.01) var spawn_chance := 0.8
## 已生成时成为高价值容器的概率。
@export_range(0, 1, 0.01) var rare_chance := 0.25


static func populate(room: Node, db: BItemDatabase, rng: RandomNumberGenerator) -> Array[BItemChest]:
	# 本次成功投放的容器，供调用方连接交互信号。
	var spawned: Array[BItemChest] = []
	# 房间中可参与保底的点。
	var enabled: Array[BSearchPoint] = []
	# 常规判定成功或保底选中的点。
	var selected: Array[BSearchPoint] = []
	# 包括嵌套在地形节点下的手工刷新点。
	var points := room.find_children("*", "BSearchPoint", true, false)
	for point: BSearchPoint in points:
		if point.spawn_chance <= 0:
			continue
		enabled.append(point)
		if point.spawn_chance >= 1 or rng.randf() < point.spawn_chance:
			selected.append(point)
	if enabled.is_empty():
		if not points.is_empty():
			push_warning("%s 的搜索刷新点全部禁用" % room.name)
		return spawned
	if selected.is_empty():
		selected.append(enabled[rng.randi_range(0, enabled.size() - 1)])
	for point in selected:
		# 每个点至多实例化一个宝箱，失败时不投放空箱。
		var chest: BItemChest = preload("res://SearchSystem/search_chest.tscn").instantiate()
		if chest.initialize(db, rng, point.rare_chance >= 1 or rng.randf() < point.rare_chance):
			point.add_child(chest)
			spawned.append(chest)
		else:
			chest.free()
			push_error("%s 无可生成的物品，请检查物品表与抽取权重" % point.name)
	return spawned
