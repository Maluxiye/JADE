# 脚本中文名：影子怪物攻击
# 脚本类型：Logic
# 脚本作用：管理起手与收招，在出手帧复核视觉和覆盖并只结算一次。
# 创建者：Maluxiye

class_name BShadowAttack
extends BShadowState

## 本次出手完成判定时报告是否命中，取消攻击不发出。
signal resolved(hit: bool)

## 只有前摇结束的瞬间可以出手，进入收招后禁止再次结算。
enum Phase { IDLE, WINDUP, RECOVERY }

## 起手至出手的秒数。
@export_range(0.05, 5.0, 0.05) var windup_s := 0.8
## 命中或扑空后不能再次起手的秒数。
@export_range(0.05, 5.0, 0.05) var recovery_s := 1.0
## 每次命中提交的生命值扣减量。
@export_range(1, 1000) var damage := 10
## 负责距离与命中检测的独立区域。
@export var area: BShadowAttackArea
## 当前阶段，供模型表现和验收读数使用。
var phase := Phase.IDLE
## 当前阶段已经过的物理时间（秒）。
var elapsed := 0.0


func try_start(target: BPlayer, seen: bool) -> bool:
	if phase != Phase.IDLE or not seen or not area.in_range(target):
		return false
	phase = Phase.WINDUP
	elapsed = 0.0
	return true


func advance(dt: float, target: BPlayer, seen: bool) -> bool:
	elapsed += dt
	if phase == Phase.WINDUP and elapsed + 0.000001 >= windup_s:
		phase = Phase.RECOVERY
		elapsed = 0.0
		# 用出手帧的视觉和受击盒判定，不能沿用起手结果。
		var hit := seen and area.covers(target)
		if hit:
			target.request_damage(damage)
		resolved.emit(hit)
	elif phase == Phase.RECOVERY and elapsed + 0.000001 >= recovery_s:
		cancel()
		return true
	return false


func cancel() -> void:
	phase = Phase.IDLE
	elapsed = 0.0
