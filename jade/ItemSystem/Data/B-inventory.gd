# 脚本中文名：通用库存
# 脚本类型：Data
# 脚本作用：校验并原子增减和转移物品数量。
# 创建者：Maluxiye

class_name BInventory
extends RefCounted

signal contents_changed

## 用于核对物品 ID 是否有效的数据库。
var _database: BItemDatabase
## 按物品 ID 记录当前库存数量。
var _items: Dictionary[StringName, int] = {}


func _init(database: BItemDatabase) -> void:
	_database = database


func get_items() -> Dictionary[StringName, int]:
	return _items.duplicate()


func _can_add(id: StringName, count: int) -> bool:
	return count > 0 and _database != null and _database.has_item(id) \
		and _items.get(id, 0) <= 9223372036854775807 - count


func add_batch(items: Dictionary[StringName, int]) -> bool:
	for id in items:
		if not _can_add(id, items[id]):
			return false
	for id in items:
		_items[id] = _items.get(id, 0) + items[id]
	if not items.is_empty():
		contents_changed.emit()
	return true


func add_item(id: StringName, count: int) -> int:
	return count if add_batch({id: count}) else 0


func remove_item(id: StringName, count: int) -> int:
	return _withdraw(null, id, count)


func transfer_to(target: BInventory, id: StringName, count: int) -> int:
	if target == null or target == self or not target._can_add(id, count):
		return 0
	return _withdraw(target, id, count)


func _withdraw(target: BInventory, id: StringName, count: int) -> int:
	if count <= 0 or _items.get(id, 0) < count or not _database.has_item(id):
		return 0
	# 扣除本次数量后的库存，归零时移除该条目。
	var remaining := _items[id] - count
	if remaining == 0:
		_items.erase(id)
	else:
		_items[id] = remaining
	if target:
		target._items[id] = target._items.get(id, 0) + count
	contents_changed.emit()
	if target:
		target.contents_changed.emit()
	return count


func total_weight() -> int:
	# 按当前各组数量累计的负重，单位为千克。
	var total := 0
	for id in _items:
		total += _database.get_item(id).weight * _items[id]
	return total
