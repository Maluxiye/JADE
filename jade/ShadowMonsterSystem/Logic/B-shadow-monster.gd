# 脚本中文名：影子怪物
# 脚本类型：Logic
# 脚本作用：采集本帧线索并协调每只怪物的行动、锁定与离场清理。
# 创建者：Maluxiye

class_name BShadowMonster
extends CharacterBody3D

## 气息采样点的最远距离（米），还需通过感知组件的强度阈值。
@export_range(0.1, 50.0, 0.1) var breath_radius := 8.0
## 随物理帧累积的游戏时间（秒），暂停时不计时。
var _time := 0.0
## 供线索和调试显示共用的游戏时间（毫秒）。
var now_ms: int:
	get:
		return roundi(_time * 1000.0)
## 当前房间提供的玩家，仅用于感知、攻击检测和锁定通知。
var _target: BPlayer
## 上一次向玩家登记的锁定状态，避免重复通知。
var _locked := false
## 采样先于状态机，使用本帧角色移动和屏息的结果。
@onready var perception: BMonsterPerception = $Perception
## 独立的记忆和行动决策。
@onready var machine: BShadowStateMachine = $StateMachine
## 负责转向、导航和身体碰撞。
@onready var movement: BShadowMovement = $Movement
## 红色占位模型，起手时后仰，出手时前倾。
@onready var _model: Node3D = $Model


func _ready() -> void:
	# 接收盒提供空间候选，分别按每个通道的采样点精确限距。
	var sphere := SphereShape3D.new()
	sphere.radius = maxf(breath_radius, perception.visual_range)
	$Perception/CollisionShape3D.shape = sphere


func bind_target(player: BPlayer) -> void:
	clear_target()
	if is_instance_valid(player) and player.is_inside_tree():
		_target = player
		_target.tree_exiting.connect(clear_target)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	if _target.is_queued_for_deletion() or is_queued_for_deletion():
		clear_target()
		return
	_time += delta
	# 只用本帧实际确认的身体视觉发起或结算攻击。
	var seen: Variant = perception.current(_target, &"visual")
	# 气息即使在视觉追踪或攻击期间也要独立刷新。
	var scent: Variant = perception.current(_target, &"breath")
	if scent != null and perception.global_position.distance_to(scent) <= breath_radius:
		machine.breath.update(scent, now_ms)
	machine.visual.update(seen, now_ms)
	machine.tick(_target, seen != null, movement.at_home(), delta, now_ms)
	movement.step(machine, delta)
	_pose()
	_report_lock(machine.is_locked())


func _pose() -> void:
	# 只改变占位模型，感知方向、身体和命中区域保持稳定。
	var attack := machine.attack
	match attack.phase:
		BShadowAttack.Phase.WINDUP:
			_model.rotation.x = 0.42 * attack.elapsed / attack.windup_s
		BShadowAttack.Phase.RECOVERY:
			_model.rotation.x = -0.65 * pow(1.0 - attack.elapsed / attack.recovery_s, 4.0)
		_:
			_model.rotation.x = 0.0


func _report_lock(active: bool) -> void:
	if active != _locked:
		_locked = active
		if is_instance_valid(_target):
			_target.set_monster_locked(self, active)


func clear_target() -> void:
	_report_lock(false)
	if is_instance_valid(_target) and _target.tree_exiting.is_connected(clear_target):
		_target.tree_exiting.disconnect(clear_target)
	_target = null
	machine.reset()
	movement.stop()
	_pose()


func _exit_tree() -> void:
	clear_target()
