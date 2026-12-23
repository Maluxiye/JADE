# 脚本中文名：纵向物品列表
# 脚本类型：Logic
# 脚本作用：绑定库存并刷新物品行，转发点击事件。
# 创建者：Maluxiye

class_name BItemList
extends VBoxContainer

signal item_clicked(id: StringName)

## 当前列表监听并展示的库存。
var _inventory: BInventory
## 用于查询物品名称和图标的数据库。
var _database: BItemDatabase


func bind(inventory: BInventory, db: BItemDatabase) -> void:
	unbind()
	_inventory = inventory
	_database = db
	_inventory.contents_changed.connect(refresh)
	refresh()


func unbind() -> void:
	if _inventory:
		_inventory.contents_changed.disconnect(refresh)
	_inventory = null
	_database = null
	_clear_rows()


func _clear_rows() -> void:
	for row in get_children():
		row.clicked.disconnect(_on_row_clicked)
		remove_child(row)
		row.queue_free()


func refresh() -> void:
	_clear_rows()
	if not _inventory:
		return
	# 本次刷新要显示的物品 ID 和数量。
	var items := _inventory.get_items()
	for id in items:
		# 当前物品行所需的物品定义。
		var data := _database.get_item(id)
		if not data:
			continue
		# 为当前物品创建的可点击列表行。
		var row := BItemRow.new()
		row.display(data, items[id], _database.get_icon(id))
		row.clicked.connect(_on_row_clicked)
		add_child(row)


func _on_row_clicked(id: StringName) -> void:
	item_clicked.emit(id)
