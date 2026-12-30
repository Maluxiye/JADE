# 脚本中文名：影子怪物追踪状态
# 脚本类型：Logic
# 脚本作用：持有单个通道的记忆并追向最后确认的位置。
# 创建者：Maluxiye

class_name BShadowTrack
extends BShadowState

## 该通道的记忆时长（毫秒），离开追踪状态仍独立计时。
@export_range(1, 60000, 1, "or_greater") var lifetime_ms := 6000
## 每个追踪节点单独记录坐标和时间，切换状态不会清除。
@onready var clue := BShadowClue.new(lifetime_ms)


func move(movement: BShadowMovement, dt: float) -> void:
	# 视觉和气息采样高度不同，导航统一以脚底为基准。
	var goal := clue.position
	goal.y = movement.spawn.y
	movement.go_to(goal, movement.chase_speed, dt)
