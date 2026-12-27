# 脚本中文名：物品面板
# 脚本类型：Manager
# 脚本作用：管理双栏库存绑定、搜索等待与单件或整组双向存取。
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
## 当前搜索的角色，用于实时读取负重上限。
var _player: BPlayer
## 本次等待已经过去的秒数。
var _elapsed := 0.0
## 显示本次存取结果的文本控件。
@onready var status: Label = %Status


func _ready() -> void:
	hide()
	left.item_clicked.connect(_transfer.bind(true))
	right.item_clicked.connect(_transfer.bind(false))
	%Close.pressed.connect(close)
	%Cancel.pressed.connect(close)


func open(chest: BItemChest, player: BPlayer) -> void:
	close()
	_chest = chest
	_player = player
	_bag = player.backpack
	chest.tree_exiting.connect(close)
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_elapsed = 0.0
	$Shade/Content.hide()
	%Animation.text = "搜索中"
	%Waiting.show()
	show()
	if chest.searched:
		_reveal()


func _process(delta: float) -> void:
	if _chest == null:
		return
	if not _chest.searched:
		_elapsed += delta
		%Animation.text = "搜索中" + "·".repeat(int(_elapsed * 4) % 4)
		if _elapsed >= _chest.duration:
			_reveal()
	else:
		_update_weight()


func _reveal() -> void:
	_chest.searched = true
	%Waiting.hide()
	%Title.text = _chest.interaction_prompt
	left.bind(_chest.inventory, GameManager.item_database)
	right.bind(_bag, GameManager.item_database)
	status.text = "左侧取出，右侧存入　·　单击 1 件，Ctrl + 单击整组"
	_update_weight()
	$Shade/Content.show()


func _update_weight() -> void:
	%Backpack.text = "背包  %d / %d kg" % [_bag.total_weight(), _player.max_weight]


func close() -> void:
	if _chest == null:
		return
	_chest.tree_exiting.disconnect(close)
	_chest = null
	_bag = null
	_player = null
	_elapsed = 0.0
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
	if not is_instance_valid(_chest) or not _chest.searched or _chest.is_queued_for_deletion():
		return
	# 扣除物品的库存，取出时为宝箱，存入时为背包。
	var source := _chest.inventory if taking else _bag
	# 接收物品的库存，取出时为背包，存入时为宝箱。
	var target := _bag if taking else _chest.inventory
	# 单击转移一件，按住 Ctrl 时转移来源库存中该物品的全部数量。
	var count: int = source.get_items().get(id, 0) if Input.is_key_pressed(KEY_CTRL) else 1
	if taking and _bag.total_weight() + count * GameManager.item_database.get_item(id).weight > _player.max_weight:
		status.text = "负重不足，未取出"
		return
	# 本次实际转移的物品数量。
	var moved := source.transfer_to(target, id, count)
	_update_weight()
	if moved == 0:
		status.text = "数量不足或物品无效，未转移"
	else:
		# 用于反馈本次操作方向的文字。
		var action := "取出" if taking else "存入"
		status.text = "%s %s × %d" % [action, GameManager.item_database.get_item(id).item_name, moved]
