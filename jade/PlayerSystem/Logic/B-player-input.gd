# 脚本中文名：玩家输入
# 脚本类型：Logic
# 脚本作用：采集持续按键并缓存未消费的单次操作。
# 创建者：Maluxiye

class_name BPlayerInput
extends Node

## 鼠标每移动一个像素转动的弧度。
@export_range(0.0001, 0.01, 0.0001) var mouse_sensitivity := 0.002
## 待下一物理帧消费的操作。
var _pending := BPlayerIntent.new()


func collect(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pending.look_delta -= event.screen_relative * mouse_sensitivity
	if event.is_action_pressed("interact"):
		_pending.interact_pressed = true
	if event.is_action_pressed("exit_hiding"):
		_pending.exit_hiding = true


func sample() -> BPlayerIntent:
	# 移交本帧事件，后续输入使用新对象。
	var intent := _pending
	clear_transient()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		intent.direction = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		intent.run_held = Input.is_action_pressed("run")
	intent.breath_held = Input.is_action_pressed("hold_breath")
	return intent


func clear_transient() -> void:
	_pending = BPlayerIntent.new()
