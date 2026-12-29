# 脚本中文名：随身背包面板
# 脚本类型：Manager
# 脚本作用：独立展示和排序随身物品，向玩家提交使用请求并管理界面凭证。
# 创建者：Maluxiye

class_name BBackpackPanel
extends CanvasLayer

## 使用该背包面板的角色。
@export var player: BPlayer
## 打开面板期间的独立操作限制与鼠标请求。
var _token: BControlToken
## 按名称排序时为真，否则按单件重量降序。
var _by_name := true


func _ready() -> void:
	hide()
	%Close.pressed.connect(close)
	%Sort.pressed.connect(_toggle_order)
	if is_instance_valid(player):
		player.tree_exiting.connect(close)
		player.backpack_requested.connect(open)


func _input(event: InputEvent) -> void:
	if _token == null:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("backpack"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("exit_hiding") and player.hiding_spot != null \
			and player.can_perform(&"exit_hiding"):
		get_viewport().set_input_as_handled()
		close()
		player.exit_hiding()


func open() -> void:
	if not is_instance_valid(player) or not player.is_node_ready() or player.control.cursor_requested \
			or not player.can_perform(&"backpack"):
		return
	_token = player.request_control(self, [&"move", &"run", &"look", &"interact"], true)
	if _token != null:
		player.input_source.clear_transient()
		player.backpack.weight_changed.connect(_refresh)
		_refresh(player.backpack.get_current_weight(), player.backpack.max_weight)
		show()


func close() -> void:
	if _token == null:
		return
	hide()
	if is_instance_valid(player):
		player.backpack.weight_changed.disconnect(_refresh)
		player.release_control(_token)
	_token = null


func _exit_tree() -> void:
	close()
	if is_instance_valid(player) and player.tree_exiting.is_connected(close):
		player.tree_exiting.disconnect(close)
	if is_instance_valid(player) and player.backpack_requested.is_connected(open):
		player.backpack_requested.disconnect(open)


func _toggle_order() -> void:
	_by_name = not _by_name
	_refresh(player.backpack.get_current_weight(), player.backpack.max_weight)


func _before(a: StringName, b: StringName) -> bool:
	# 排序只改变展示顺序，保留原库存和宝箱列表的顺序。
	var first := GameManager.item_database.get_item(a)
	# 重量相同的两组物品也按名称排序。
	var second := GameManager.item_database.get_item(b)
	if not _by_name and first.weight != second.weight:
		return first.weight > second.weight
	return first.item_name < second.item_name


func _refresh(weight: int, limit: int) -> void:
	%Weight.text = "%d / %d kg" % [weight, limit]
	%Sort.text = "按重量排序" if _by_name else "按名称排序"
	for row in %Rows.get_children():
		%Rows.remove_child(row)
		row.queue_free()
	# 读取当前库存快照，重新生成可操作的行。
	var items := player.backpack.inventory.get_items()
	# 排序不影响背包内的数量和重量。
	var ids := items.keys()
	ids.sort_custom(_before)
	for id in ids:
		# 与宝箱面板共用图标、物品名及提示。
		var row := BItemRow.new()
		row.display(GameManager.item_database.get_item(id), items[id], GameManager.item_database.get_icon(id))
		row.disabled = not player.can_use_item(id)
		row.clicked.connect(_request_use)
		%Rows.add_child(row)
	%Status.text = "背包里还没有物品" if ids.is_empty() else "单击可用物品提交使用请求"


func _request_use(id: StringName) -> void:
	if _token != null and player.request_item_use(id):
		%Status.text = "已请求使用%s" % GameManager.item_database.get_item(id).item_name
	else:
		%Status.text = "当前无法使用该物品"
