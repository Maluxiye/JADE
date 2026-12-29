# 脚本中文名：怪物线索决策
# 脚本类型：Logic
# 脚本作用：根据目标实时与历史线索选择追击、调查或放弃，仅在干预成功时要求退出。
# 创建者：Maluxiye

class_name BMonsterAI
extends Node

## 基础决策只表示意图，移动和攻击由具体怪物实现。
enum Decision { IDLE, INVESTIGATE, CHASE }

## 提供本怪物可获得的线索。
@export var perception: BMonsterPerception
## 当前追踪的角色。
@export var target: BPlayer
## 最近一次确认的目标坐标，不随隐藏中的玩家移动。
var last_position := Vector3.ZERO


func decide() -> Decision:
	if not is_instance_valid(perception) or not is_instance_valid(target):
		return Decision.IDLE
	# 实时身体视觉可直接追击，其他线索只提供调查位置。
	var seen: Variant = perception.current(target, &"visual")
	if seen != null:
		last_position = seen
		return Decision.CHASE
	# 从尚未过期的目标线索中选取最新快照，兼容声音延迟投递。
	var latest: BClueRecord
	for record in perception.recent():
		if record.target_id == target.get_instance_id() and (latest == null or record.time_ms >= latest.time_ms):
			latest = record
	if latest == null:
		return Decision.IDLE
	last_position = latest.position
	return Decision.INVESTIGATE


func intervene(spot: BHidingSpot, succeeded: bool, require_exit: bool) -> bool:
	if not succeeded or not require_exit or not is_instance_valid(spot) \
			or not is_instance_valid(target) or target.hiding_spot != spot:
		return false
	spot.force_exit()
	return true
