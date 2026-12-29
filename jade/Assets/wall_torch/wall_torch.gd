# 脚本中文名：挂壁火把
# 脚本类型：Logic
# 脚本作用：控制挂壁火把的点燃、熄灭、火星发射和灯光闪烁。
# 创建者：Maluxiye

extends Node3D

# 安装时将根节点贴在墙面上，局部 +Z 轴朝向墙外。

## 控制火焰、点光源和火星的开关，熄灭后停止逐帧更新亮度。
@export var lit := true:
	set(value):
		lit = value
		if is_node_ready():
			_apply_state()
## 点光源的基础亮度，最小为 0，可超过 8。照明半径由 Firelight 的 omni_range 设置。
@export_range(0.0, 8.0, 0.01, "or_greater") var energy := 0.55
## 亮度波动幅度，范围为 0～1，设为 0 时亮度恒定。
@export_range(0.0, 1.0, 0.01) var flicker := 0.16

## 照亮周围物体的点光源，照明半径以米为单位。
@onready var _light: OmniLight3D = $Firelight
## 承载体积火焰材质的盒状网格。
@onready var _fire: MeshInstance3D = $Flame
## 随火把点燃而开始发射的火星粒子系统。
@onready var _sparks: CPUParticles3D = $Cinders
## 以随机偏移量起算的闪烁时间，单位为秒，熄灭时暂停累加。
var _time := 0.0


func _ready() -> void:
	# 每支火把单独复制材质以设置随机相位，网格和噪声纹理仍然共享。
	var material := _fire.material_override.duplicate() as ShaderMaterial
	_time = randf() * 31.0
	material.set_shader_parameter("phase", _time)
	_fire.material_override = material
	_apply_state()


## 同步火焰、灯光和火星，点燃时立即刷新亮度。
func _apply_state() -> void:
	_fire.visible = lit
	_light.visible = lit
	_sparks.visible = lit
	_sparks.emitting = lit
	set_process(lit)
	if lit:
		_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	# 叠加三种频率的正弦波，避免亮度按单一节奏重复闪烁。
	var wave := 0.52 * sin(11.1 * _time) + 0.33 * sin(17.47 * _time) + 0.24 * sin(26.9 * _time)
	_light.light_energy = energy * (1.0 + wave * flicker)
