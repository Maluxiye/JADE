# 脚本中文名：玩家提示界面
# 脚本类型：Logic
# 脚本作用：显示生命、体力、肺活量、交互提示、房间反馈与危险警告。
# 创建者：Maluxiye

class_name BPlayerHud
extends CanvasLayer

## 当前可执行的交互操作。
@onready var _prompt: Label = $Messages/Prompt
## 临时显示的房间消息。
@onready var _feedback: Label = $Messages/Feedback
## 消息自动隐藏的倒计时。
@onready var _feedback_timer: Timer = $FeedbackTimer
## 独立于搜索面板的锁定警告。
@onready var _warning: Label = $Warning


func _ready() -> void:
	_feedback_timer.timeout.connect(_feedback.hide)


func show_health(current: int, maximum: int) -> void:
	$Health.text = "生命  %d / %d" % [current, maximum]
	$Health.visible = current < maximum


func show_reserves(stamina: float, lung_capacity: float) -> void:
	$Reserves/Stamina.visible = stamina < 1.0
	$Reserves/Stamina/Bar.value = stamina
	$Reserves/LungCapacity.visible = lung_capacity < 1.0
	$Reserves/LungCapacity/Bar.value = lung_capacity


func show_prompt(message: String) -> void:
	_prompt.text = message
	_prompt.visible = not message.is_empty()


func show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.show()
	_feedback_timer.start()


func show_danger(active: bool) -> void:
	_warning.visible = active


func clear_room() -> void:
	show_prompt("")
	_feedback_timer.stop()
	_feedback.hide()
