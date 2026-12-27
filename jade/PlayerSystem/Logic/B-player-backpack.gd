# 脚本中文名：玩家背包
# 脚本类型：Logic
# 脚本作用：持有玩家库存，校验负重并处理物品接收和双向存取。
# 创建者：Maluxiye

class_name BPlayerBackpack
extends Node

signal weight_changed(current: int, limit: int)

## 玩家当前负重上限，单位为千克，降低上限时保留已有物资。
@export_range(0, 1000, 1, "or_greater") var max_weight := 10:
	set(value):
		max_weight = maxi(0, value)
		if is_node_ready():
			_notify_weight()

## 仅供列表绑定和查询，存入操作通过背包接口校验。
var inventory := BInventory.new(GameManager.item_database, _fits_weight)


func _ready() -> void:
	inventory.contents_changed.connect(_notify_weight)


func _notify_weight() -> void:
	weight_changed.emit(get_current_weight(), max_weight)


func get_current_weight() -> int:
	return inventory.total_weight()


func get_remaining_weight() -> int:
	return maxi(0, max_weight - get_current_weight())


func is_overweight() -> bool:
	return get_current_weight() > max_weight


func can_receive(id: StringName, count: int) -> bool:
	return inventory.can_add_batch({id: count})


func _fits_weight(items: Dictionary[StringName, int]) -> bool:
	# 整批共享可用重量，单位为千克，超重时仍允许向外存放。
	var remaining := max_weight - get_current_weight()
	if remaining < 0:
		return false
	for id in items:
		# 按剩余额度检查单件重量，先除后乘以避免大数量溢出。
		var weight := GameManager.item_database.get_item(id).weight
		@warning_ignore("integer_division")
		if weight > 0 and items[id] > remaining / weight:
			return false
		remaining -= weight * items[id]
	return true


func try_receive(id: StringName, count: int) -> int:
	return inventory.add_item(id, count)


func try_take_from(source: BInventory, id: StringName, count: int) -> int:
	if source == null:
		return 0
	return source.transfer_to(inventory, id, count)


func try_store_to(target: BInventory, id: StringName, count: int) -> int:
	return inventory.transfer_to(target, id, count)
