# 脚本中文名：物品面板
# 脚本类型：Manager
# 脚本作用：显示等待动画和双栏库存，转发关闭与物品转移请求。
# 创建者：Maluxiye

class_name BItemPanel
extends CanvasLayer

signal close_requested
signal transfer_requested(id: StringName, taking: bool, whole: bool)

## 左栏列表，显示宝箱内的物品。
@onready var left: BItemList = %Stock
## 右栏列表，显示玩家背包中的物品。
@onready var right: BItemList = %Bag
## 显示本次存取结果的文本控件。
@onready var status: Label = %Status


func _ready() -> void:
	hide()
	left.item_clicked.connect(_transfer.bind(true))
	right.item_clicked.connect(_transfer.bind(false))
	%Close.pressed.connect(close_requested.emit)
	%Cancel.pressed.connect(close_requested.emit)


func show_waiting() -> void:
	$Shade/Content.hide()
	%Animation.text = "搜索中"
	%Waiting.show()
	show()


func animate_waiting(seconds: float) -> void:
	%Animation.text = "搜索中" + "·".repeat(int(seconds * 4) % 4)


func show_items(title: String, stock: BInventory, bag: BInventory) -> void:
	%Waiting.hide()
	%Title.text = title
	left.bind(stock, GameManager.item_database)
	right.bind(bag, GameManager.item_database)
	status.text = "左侧取出，右侧存入　·　单击 1 件，Ctrl + 单击整组"
	$Shade/Content.show()
	show()


func update_weight(current: int, limit: int) -> void:
	%Backpack.text = "背包  %d / %d kg" % [current, limit]


func dismiss() -> void:
	left.unbind()
	right.unbind()
	hide()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_requested.emit()


func _transfer(id: StringName, taking: bool) -> void:
	transfer_requested.emit(id, taking, Input.is_key_pressed(KEY_CTRL))


func show_result(id: StringName, taking: bool, moved: int, overweight: bool) -> void:
	if overweight:
		status.text = "负重不足，未取出"
	elif moved == 0:
		status.text = "数量不足或物品无效，未转移"
	else:
		# 根据玩家操作方向显示实际移动的件数。
		var action := "取出" if taking else "存入"
		status.text = "%s %s × %d" % [action, GameManager.item_database.get_item(id).item_name, moved]
