# 脚本中文名：持续线索表
# 脚本类型：Data
# 脚本作用：合并同一目标同一通道的候选并保留最强命中。
# 创建者：Maluxiye

class_name BSenseCache
extends RefCounted

## 以目标实例 ID 和通道为两级键，值为已提交的命中。
var confirmed: Dictionary[int, Dictionary] = {}
## 当前采样轮的候选表，键与已提交表一致。
var pending: Dictionary[int, Dictionary] = {}


func current(id: int, channel: StringName) -> BSenseResult:
	return confirmed.get(id, {}).get(channel)


func offer(result: BSenseResult) -> void:
	if result == null:
		return
	# 不同观察者分别维护自己的表。
	var id := result.target_id
	if not pending.has(id):
		pending[id] = {}
	if result.preferred_to(pending[id].get(result.channel), current(id, result.channel)):
		pending[id][result.channel] = result


func commit() -> Dictionary:
	# 交换结果表后返回上一轮供调用方比较变化。
	var previous := confirmed
	confirmed = pending
	pending = {}
	return previous
