# 脚本中文名：第一人称镜头
# 脚本类型：Logic
# 脚本作用：控制俯仰和镜头起伏，提供独立的稳定交互视点。
# 创建者：Maluxiye

class_name BCameraRig
extends Node3D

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
