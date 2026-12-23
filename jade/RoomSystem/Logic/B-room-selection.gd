# 脚本中文名：房间抽取
# 脚本类型：Logic
# 脚本作用：校验房间目录并先按权重抽取类型，再从该类型内等概率抽取地形。
# 创建者：Maluxiye

class_name BRoomSelection
extends RefCounted


## 检查房间目录中的类型、权重和房间标识，返回首个配置错误，校验通过时返回空字符串。
static func get_catalog_error(types: Array[BRoomTypeData], first_room: BRoomData) -> String:
	# 记录已登记的房间 ID，保留首房引用以允许它在随机池中登记一次。
	var room_ids: Dictionary[StringName, BRoomData] = {first_room.room_id: first_room}
	# 记录已检查的房间类型，用于发现重复配置。
	var configured_types: Dictionary[int, bool] = {}
	for type_data in types:
		if type_data == null:
			continue
		if configured_types.has(type_data.room_type):
			return "房间类型 %d 重复配置。" % type_data.room_type
		configured_types[type_data.room_type] = true
		if not is_finite(type_data.weight) or type_data.weight < 0.0:
			return "房间类型 %d 的权重必须是有限的非负数。" % type_data.room_type
		for room in type_data.rooms:
			if room == null:
				continue
			if room.room_id.is_empty():
				return "房间类型 %d 中有地形缺少房间 ID。" % type_data.room_type
			if room.room_type != type_data.room_type:
				return "房间 %s 的类型与所在清单不一致。" % room.room_id
			if room_ids.has(room.room_id):
				# 固定首房可以作为同一份资源登记到随机池中一次。
				if room != first_room or room_ids[room.room_id] != first_room:
					return "房间 ID %s 重复。" % room.room_id
			room_ids[room.room_id] = null
	return ""


## 按权重抽取可用的房间类型，再等概率抽取该类型下的有效地形，无可用地形时返回空值。
static func pick_next(types: Array[BRoomTypeData], rng: RandomNumberGenerator) -> BRoomData:
	# 具有可用地形且权重大于零的类型权重。
	var eligible_weights: Array[float] = []
	# 各类型的可用地形池，索引与有效权重一一对应。
	var room_pools: Array[Array] = []
	# 有效类型中的最大权重，用作缩放权重的除数。
	var largest_weight := 0.0
	for type_data in types:
		if type_data == null or type_data.weight <= 0.0:
			continue
		# 当前类型下可成功实例化的地形清单。
		var rooms: Array[BRoomData] = []
		for room in type_data.rooms:
			if room != null and room.scene != null and room.scene.can_instantiate():
				rooms.append(room)
		if not rooms.is_empty():
			room_pools.append(rooms)
			eligible_weights.append(type_data.weight)
			largest_weight = maxf(largest_weight, type_data.weight)
	if room_pools.is_empty():
		return null

	# 按最大权重等比例缩放后供随机抽取使用的权重。
	var weights := PackedFloat32Array()
	for weight in eligible_weights:
		weights.append(weight / largest_weight)
	# 按权重抽中的类型所对应的地形池。
	var pool: Array = room_pools[rng.rand_weighted(weights)]
	return pool[rng.randi_range(0, pool.size() - 1)]
