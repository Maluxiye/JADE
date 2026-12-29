# 脚本中文名：第一人称镜头
# 脚本类型：Logic
# 脚本作用：控制俯仰和镜头起伏，提供独立的稳定交互视点。
# 创建者：Maluxiye

class_name BCameraRig
extends Node3D

## 单程镜头移动与遮罩渐变共用的秒数。
@export_range(0.0, 2.0, 0.05) var hiding_duration := 0.5
## 仅遮挡场景的屏幕遮罩，位于背包和玩家提示下层。
@onready var mask: ColorRect = $HidingOverlay/Mask
## 同一时间只运行一次镜头和遮罩过渡。
var _transition: Tween
## 最大俯仰角，单位为弧度。
const MAX_LOOK_PITCH := deg_to_rad(89.0)
## 走动时镜头上下起伏的最大幅度，单位为米，设为零关闭走动起伏。
@export_range(0.0, 0.1, 0.001) var walk_bob_height := 0.02
## 冲刺时镜头上下起伏的最大幅度，单位为米，设为零关闭冲刺起伏。
@export_range(0.0, 0.1, 0.001) var run_bob_height := 0.035
## 按实际行进距离推进的起伏相位，单位为弧度。
var _phase := 0.0
## 落地时的镜头下沉量，单位为米。
var _dip := 0.0
## 控制垂直角度的旋转轴。
@onready var pivot: Node3D = $PitchPivot
## 不受镜头起伏影响的交互起点。
@onready var origin: Node3D = $PitchPivot/InteractionOrigin
## 仅对画面相机和灯笼施加偏移。
@onready var effects: Node3D = $PitchPivot/CameraEffects
## 实际渲染视野的相机。
@onready var camera: Camera3D = $PitchPivot/CameraEffects/Camera3D


func transitioning() -> bool:
	return _transition != null and _transition.is_valid()


func transition_view(previous: Transform3D, entering: bool) -> void:
	if transitioning():
		_transition.kill()
	if hiding_duration <= 0.0:
		finish_view(entering)
		return
	mask.show()
	camera.global_transform = previous
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transition.tween_method(_blend_view.bind(previous, mask.modulate.a, float(entering)), 0.0, 1.0, hiding_duration)
	_transition.tween_callback(finish_view.bind(entering))


func _blend_view(weight: float, start: Transform3D, opacity: float, target: float) -> void:
	# 使用实时目标视点，退出途中恢复行走也能连续接回玩家镜头。
	var destination := effects.global_transform
	# 水平和俯仰分别插值，避免从反方向进入时画面侧倾。
	var angles := start.basis.get_euler()
	# 取最短水平转向，保留水平地平线。
	var end := destination.basis.get_euler()
	angles.y = lerp_angle(angles.y, end.y, weight)
	angles.x = lerpf(angles.x, end.x, weight)
	camera.global_transform = Transform3D(Basis.from_euler(angles), start.origin.lerp(destination.origin, weight))
	mask.modulate.a = lerpf(opacity, target, weight)


func finish_view(hidden: bool) -> void:
	if transitioning():
		_transition.kill()
	_transition = null
	camera.transform = Transform3D.IDENTITY
	mask.modulate.a = float(hidden)
	mask.visible = hidden


func apply_pitch(angle: float) -> void:
	pivot.rotation.x = clampf(pivot.rotation.x + angle, -MAX_LOOK_PITCH, MAX_LOOK_PITCH)


func update_effects(result: BMotionResult, running: bool, delta: float) -> void:
	# 仅在地面上主动前进时起伏。
	var bob := 0.0
	if result.ground_distance > 0.0001:
		_phase = fmod(_phase + result.ground_distance * TAU / 1.6, TAU)
		bob = sin(_phase) * (run_bob_height if running else walk_bob_height)
	else:
		_phase = 0.0
	_dip = 0.035 if result.landed else move_toward(_dip, 0.0, delta * 0.25)
	effects.position.y = bob - _dip


func reset_view() -> void:
	pivot.rotation.x = 0.0
	_phase = 0.0
	_dip = 0.0
	effects.position = Vector3.ZERO
