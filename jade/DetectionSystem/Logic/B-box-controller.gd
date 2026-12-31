# 脚本中文名：盒子控制器
# 脚本类型：Logic
# 脚本作用：为单个组件保存模式、开关和独立的效果凭证。
# 创建者：Maluxiye

class_name BBoxController
extends RefCounted

## 只读的当前模式，空值表示默认全部开启。
var profile: BModeProfile
## 整个组件显式暂停，优先于模式开关。
var stopped := false
## 按盒子 ID 保存对当前模式的基础开关修改。
var switches: Dictionary[StringName, bool] = {}
## 按效果实例 ID 保存本组件的独立效果。
var _effects: Dictionary[int, BBoxEffect] = {}


func enabled(id: StringName) -> bool:
	return not stopped and switches.get(id, profile == null or profile.includes(id))


func factor(id: StringName, channel: StringName) -> float:
	if not enabled(id):
		return 0.0
	# 所有同类效果也匹配后加入的盒子。
	var value := 1.0
	for effect in _effects.values():
		if effect.matches(id, channel):
			value = BStrengthRule.scaled(value, effect.multiplier)
	return value


func apply(issuer: Node, multiplier: float, channel: StringName, id: StringName) -> int:
	if not is_instance_valid(issuer) or not issuer.is_inside_tree() or issuer.is_queued_for_deletion() \
			or not is_finite(multiplier) or multiplier < 0.0:
		return 0
	# 每次创建独立效果，同一来源也能分开撤销。
	var effect := BBoxEffect.new(issuer.get_instance_id(), multiplier, channel, id)
	# Godot 实例 ID 在本次运行内唯一。
	var token := effect.get_instance_id()
	_effects[token] = effect
	issuer.tree_exiting.connect(effect.on_exit.bind(release))
	return token


func release(token: int) -> void:
	# 只清理这一项及对应的退出监听。
	var effect: BBoxEffect = _effects.get(token)
	if effect == null:
		return
	_effects.erase(token)
	# 来源可能已经退出或销毁。
	var issuer := instance_from_id(effect.issuer_id) as Node
	if issuer != null and issuer.tree_exiting.is_connected(effect.on_exit.bind(release)):
		issuer.tree_exiting.disconnect(effect.on_exit.bind(release))


func clear() -> void:
	for token in _effects.keys():
		release(token)
	switches.clear()
	profile = null
	stopped = false
