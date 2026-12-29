# 脚本中文名：玩家操作控制
# 脚本类型：Logic
# 脚本作用：合并各来源的操作限制并管理鼠标模式。
# 创建者：Maluxiye

class_name BPlayerControl
extends Node

## 所有隐藏点共用玩家侧的观察角度、物品和禁用动作规则。
@export var hiding_rules := BHidingRules.new()
## 按申请编号保存有效凭证。
var _tokens: Dictionary[int, BControlToken] = {}
## 所有申请禁止的动作名集合。
var _blocked: Array[StringName] = []
## 下一张凭证使用的编号。
var _next_id := 1
## 首次请求显示鼠标前的模式。
var _previous_mouse: Input.MouseMode
## 是否有界面正在占用鼠标。
var cursor_requested := false


func request(source: Node, actions: Array[StringName], show_cursor := false) -> BControlToken:
	if not is_instance_valid(source) or not source.is_inside_tree() or source.is_queued_for_deletion():
		return null
	# 每次申请独立分配，避免同一来源的多次调用相互覆盖。
	var token := BControlToken.new()
	token.id = _next_id
	_next_id += 1
	token.source = source
	token.actions = actions.duplicate()
	token.show_cursor = show_cursor
	_tokens[token.id] = token
	# 同一来源只监听一次离场。
	var cleanup := release_owner.bind(source)
	if not source.tree_exiting.is_connected(cleanup):
		source.tree_exiting.connect(cleanup)
	_rebuild()
	return token


func release(token: BControlToken) -> void:
	if token == null or _tokens.get(token.id) != token:
		return
	_tokens.erase(token.id)
	_rebuild()
	for other in _tokens.values():
		if other.source == token.source:
			return
	_disconnect_source(token.source)


func _disconnect_source(source: Node) -> void:
	# 与申请时相同的离场回调。
	var cleanup := release_owner.bind(source)
	if is_instance_valid(source) and source.tree_exiting.is_connected(cleanup):
		source.tree_exiting.disconnect(cleanup)


func release_owner(source: Node) -> void:
	for token in _tokens.values():
		if token.source == source:
			_tokens.erase(token.id)
	_disconnect_source(source)
	_rebuild()


func _rebuild() -> void:
	_blocked.clear()
	# 任一界面仍需要指针时保持可见。
	var visible_cursor := false
	for token in _tokens.values():
		visible_cursor = visible_cursor or token.show_cursor
		for action in token.actions:
			if not _blocked.has(action):
				_blocked.append(action)
	if visible_cursor != cursor_requested:
		if visible_cursor:
			_previous_mouse = Input.mouse_mode
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = _previous_mouse
		cursor_requested = visible_cursor


func allows(action: StringName) -> bool:
	return not _blocked.has(action)


func has_restrictions() -> bool:
	return not _blocked.is_empty()


func filter_intent(intent: BPlayerIntent) -> BPlayerIntent:
	if not allows(&"move"):
		intent.direction = Vector2.ZERO
	if not allows(&"look"):
		intent.look_delta = Vector2.ZERO
	intent.exit_hiding = intent.exit_hiding and allows(&"exit_hiding")
	intent.interact_pressed = intent.interact_pressed and allows(&"interact")
	intent.breath_held = intent.breath_held and allows(&"hold_breath")
	intent.run_held = intent.run_held and allows(&"run")
	return intent


func _exit_tree() -> void:
	for token in _tokens.values():
		_disconnect_source(token.source)
	_tokens.clear()
	_rebuild()
