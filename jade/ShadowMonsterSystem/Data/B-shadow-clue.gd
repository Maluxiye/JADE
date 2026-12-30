# 脚本中文名：影子怪物线索
# 脚本类型：Data
# 脚本作用：独立保存一个感知通道最后确认的坐标和到期时刻。
# 创建者：Maluxiye

class_name BShadowClue
extends RefCounted

## 最后确认的世界坐标，目标消失后不再变化。
var position := Vector3.ZERO
## 本怪物物理时钟上的最后采样时刻（毫秒），-1 表示从未确认。
var confirmed_ms := -1
## 从最后确认起保留的毫秒数，到期帧即失效。
var lifetime_ms: int


func _init(duration_ms: int) -> void:
	lifetime_ms = duration_ms


func update(sample: Variant, now_ms: int) -> void:
	if sample is Vector3:
		position = sample
		confirmed_ms = now_ms


func is_valid(now_ms: int) -> bool:
	return confirmed_ms >= 0 and now_ms < confirmed_ms + lifetime_ms


func clear() -> void:
	position = Vector3.ZERO
	confirmed_ms = -1
