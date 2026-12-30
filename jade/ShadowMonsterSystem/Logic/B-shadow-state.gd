# 脚本中文名：影子怪物状态节点
# 脚本类型：Logic
# 脚本作用：控制当前状态的显示、处理和特效启停并通知进入与退出。
# 创建者：Maluxiye

class_name BShadowState
extends Node3D

## 本状态启用后发出，可连接自定义动画或音效。
signal entered
## 本状态停用后发出，便于清理独立于节点可见性的效果。
signal exited

## 当前是否已进入该状态，持续执行同一行动不会重复触发。
var active := false
## 仅接管初始开启发射的直属粒子，嵌套特效可自行监听信号。
var _particles: Array[Node] = []


func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_DISABLED
	for child in get_children():
		if (child is GPUParticles3D or child is CPUParticles3D) and child.emitting:
			_particles.append(child)
			child.emitting = false


func enter() -> void:
	if active:
		return
	active = true
	process_mode = PROCESS_MODE_INHERIT
	show()
	for particle in _particles:
		if is_instance_valid(particle):
			particle.restart()
			particle.emitting = true
	entered.emit()


func leave() -> void:
	if not active:
		return
	active = false
	hide()
	process_mode = PROCESS_MODE_DISABLED
	for particle in _particles:
		if is_instance_valid(particle):
			particle.emitting = false
	exited.emit()


func move(movement: BShadowMovement, _dt: float) -> void:
	# 默认保持原地，攻击期间也遵循这一规则。
	movement.stop()
