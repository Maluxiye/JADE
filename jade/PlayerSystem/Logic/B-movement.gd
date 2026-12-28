# 脚本中文名：玩家移动
# 脚本类型：Logic
# 脚本作用：统一执行主动移动、推力和重力并测量有效步距。
# 创建者：Maluxiye

class_name BMovement
extends Node

## 步行速度，单位为米每秒。
@export_range(0.1, 20.0, 0.1, "or_greater") var walk_speed := 4.0
## 奔跑速度，单位为米每秒。
@export_range(0.1, 20.0, 0.1, "or_greater") var run_speed := 6.0
## 主动移动的非负速度倍率。
@export_range(0.0, 3.0, 0.05, "or_greater") var speed_scale := 1.0
## 外部系统持续施加的世界速度，单位为米每秒，结束时由来源归零。
var external_velocity := Vector3.ZERO
## 只累计重力速度，避免重复叠加外部推力。
var _fall_speed := 0.0
## 传送后等待重新建立地面接触，避免误报落地。
var _reset_pending := true
## 承担物理碰撞的玩家身体。
@onready var body: CharacterBody3D = get_parent()


func step(delta: float, intent: BPlayerIntent, mode: BMovementStateMachine.Mode) -> BMotionResult:
	# 开始移动前的地面状态。
	var was_grounded := body.is_on_floor() and not _reset_pending
	# 当前模式允许的水平速度，单位为米每秒。
	var speed := walk_speed
	if mode == BMovementStateMachine.Mode.IDLE:
		speed = 0.0
	elif mode == BMovementStateMachine.Mode.RUN:
		speed = run_speed
	# 主动速度不包含平台和外部位移。
	var active := body.global_basis * Vector3(intent.direction.x, 0.0, intent.direction.y)
	active *= speed * maxf(speed_scale, 0.0)
	if not was_grounded:
		_fall_speed += body.get_gravity().y * delta
	body.velocity = active + external_velocity + Vector3.UP * _fall_speed
	body.move_and_slide()
	# 使用碰撞后位移，传送不会计入本帧。
	var result := BMotionResult.new()
	result.position = body.global_position
	result.horizontal_delta = body.get_position_delta()
	result.horizontal_delta.y = 0.0
	result.grounded = body.is_on_floor()
	result.landed = result.grounded and not was_grounded and not _reset_pending
	if result.grounded:
		_fall_speed = 0.0
		_reset_pending = false
	if was_grounded and result.grounded and not active.is_zero_approx():
		# 扣除载运与推力，沿主动方向计量并以实际位移为上限。
		var relative := result.horizontal_delta - (body.get_platform_velocity() + external_velocity) * delta
		result.ground_distance = clampf(relative.dot(active.normalized()), 0.0,
			minf(active.length() * delta, result.horizontal_delta.length()))
	return result


func reset_motion() -> void:
	body.velocity = Vector3.ZERO
	_fall_speed = 0.0
	external_velocity = Vector3.ZERO
	_reset_pending = true
