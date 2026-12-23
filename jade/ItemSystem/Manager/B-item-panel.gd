# 脚本中文名：物品面板
# 脚本类型：Manager
# 脚本作用：管理双栏库存绑定、数量选择与双向存取。
# 创建者：Maluxiye

class_name BItemPanel
extends CanvasLayer

## 当前打开的宝箱，提供左栏库存。
var _chest: BItemChest
## 当前玩家的背包，提供右栏库存。
var _bag: BInventory
## 打开面板前的鼠标模式，关闭时恢复。
var _mouse_mode: Input.MouseMode
## 左栏列表，显示宝箱内的物品。
@onready var left: BItemList = %Stock
## 右栏列表，显示玩家背包中的物品。
@onready var right: BItemList = %Bag
## 玩家选择的单次存取数量。
@onready var amount: SpinBox = %Amount
## 显示本次存取结果的文本控件。
@onready var status: Label = %Status


func _ready() -> void:
	hide()
	left.item_clicked.connect(_transfer.bind(true))
	right.item_clicked.connect(_transfer.bind(false))
	%Close.pressed.connect(close)


func open(chest: BItemChest, bag: BInventory) -> void:
	close()
	_chest = chest
	_bag = bag
	chest.tree_exiting.connect(close)
	%Title.text = chest.interaction_prompt
	left.bind(chest.inventory, GameManager.item_database)
	right.bind(bag, GameManager.item_database)
	amount.value = 1
	status.text = "点击左侧取出，点击右侧存入"
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()


func close() -> void:
	if _chest == null:
		return
	_chest.tree_exiting.disconnect(close)
	_chest = null
	_bag = null
	left.unbind()
	right.unbind()
	hide()
	Input.mouse_mode = _mouse_mode


func _exit_tree() -> void:
	close()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _transfer(id: StringName, taking: bool) -> void:
	if not is_instance_valid(_chest) or _chest.is_queued_for_deletion():
		return
	# 扣除物品的库存，取出时为宝箱，存入时为背包。
	var source := _chest.inventory if taking else _bag
	# 接收物品的库存，取出时为背包，存入时为宝箱。
	var target := _bag if taking else _chest.inventory
	# 本次实际转移的物品数量。
	var moved := source.transfer_to(target, id, int(amount.value))
	if moved == 0:
		status.text = "数量不足或物品无效，未转移"
	else:
		# 用于反馈本次操作方向的文字。
		var action := "取出" if taking else "存入"
		status.text = "%s %s × %d" % [action, GameManager.item_database.get_item(id).item_name, moved]
