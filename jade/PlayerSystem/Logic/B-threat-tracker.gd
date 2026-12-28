# 脚本中文名：威胁追踪
# 脚本类型：Logic
# 脚本作用：按怪物实例追踪锁定并在来源离场时自动清理。
# 创建者：Maluxiye

class_name BThreatTracker
extends Node

## 首个来源锁定或最后一个来源解除时报告危险状态。
signal danger_changed(active: bool)

## 按实例编号记录仍锁定玩家的怪物。
var _sources: Dictionary[int, Node] = {}


func set_locked(source: Node, locked: bool) -> void:
	if not is_instance_valid(source):
		return
	# 同一怪物重复锁定只记一次。
	var id := source.get_instance_id()
	if _sources.has(id) == locked:
		return
	# 离场视为解除对应怪物的锁定。
	var cleanup := set_locked.bind(source, false)
	if locked:
		if not source.is_inside_tree() or source.is_queued_for_deletion():
			return
		_sources[id] = source
		source.tree_exiting.connect(cleanup)
	else:
		_sources.erase(id)
		source.tree_exiting.disconnect(cleanup)
	if _sources.size() == (1 if locked else 0):
		danger_changed.emit(locked)


func is_threatened() -> bool:
	return not _sources.is_empty()
