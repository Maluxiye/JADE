# 脚本中文名：第一人称玩家
# 脚本类型：Logic
# 脚本作用：控制玩家的第一人称视角、步行和场景交互。
# 创建者：Maluxiye

class_name BPlayer
extends CharacterBody3D

## 当前背包负重上限，单位为千克，可随角色成长变化。
@export_range(0, 1000, 1, "or_greater") var max_weight := 10

## 玩家随身携带的物品库存。
var backpack := BInventory.new(GameManager.item_database)
## 玩家打开宝箱时使用的双栏存取面板。
var item_panel: BItemPanel = preload("res://ItemSystem/item_panel.tscn").instantiate()

## 相机向上或向下转动的最大角度，以弧度表示。
const MAX_LOOK_PITCH := deg_to_rad(89.0)

## 玩家水平步行速度，单位为米每秒。
@export_range(0.1, 20.0, 0.1, "or_greater") var walk_speed := 4.0
## 鼠标每移动一个像素对应的视角旋转弧度。
@export_range(0.0001, 0.01, 0.0001) var mouse_sensitivity := 0.002
## 负责查找交互目标并处理玩家的交互请求。
@export var interaction_manager: BInteractionManager
## 提供房间切换通知和操作反馈的房间管理器。
@export var room_manager: BRoomManager

## 控制第一人称俯仰角并提供交互视点的相机。
@onready var _camera: Camera3D = $Camera3D
## 显示当前目标可执行操作的提示标签。
@onready var _prompt: Label = $InteractionHUD/Messages/Prompt
## 显示房间切换和交互结果的消息标签。
@onready var _feedback: Label = $InteractionHUD/Messages/Feedback
## 控制反馈消息在屏幕上的停留时间。
@onready var _feedback_timer: Timer = $InteractionHUD/FeedbackTimer


## 玩家节点就绪时捕获鼠标，启用第一人称视角控制。
func _ready() -> void:
	add_child(item_panel)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(room_manager):
		room_manager.feedback_requested.connect(_show_feedback)
		room_manager.room_changed.connect(_on_room_changed)
	_feedback_timer.timeout.connect(_feedback.hide)


## 处理未被界面消费的输入，切换鼠标捕获状态并更新朝向和俯仰角。
func _unhandled_input(event: InputEvent) -> void:
	if item_panel.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		_camera.rotation.x = clampf(
			_camera.rotation.x - event.screen_relative.y * mouse_sensitivity,
			-MAX_LOOK_PITCH,
			MAX_LOOK_PITCH
		)


## 每个物理帧施加重力，并在鼠标被捕获时按玩家朝向处理步行输入。
func _physics_process(delta: float) -> void:
	if item_panel.visible:
		velocity = Vector3.ZERO
		_prompt.hide()
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	# 玩家输入的左右和前后移动分量。
	var movement := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector(
			"move_left", "move_right", "move_forward", "move_backward"
		)

	# 按玩家朝向转换到世界坐标系的水平移动方向。
	var direction := global_transform.basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * walk_speed
	velocity.z = direction.z * walk_speed
	move_and_slide()
	_update_interaction()


## 从相机位置查询交互提示，并在按下交互键时向交互管理器提交请求。
func _update_interaction() -> void:
	if not is_instance_valid(interaction_manager) or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_prompt.hide()
		return

	if Input.is_action_just_pressed("interact"):
		interaction_manager.try_interact(self, _camera)
		if item_panel.visible:
			_prompt.hide()
			return

	# 当前交互目标的提示文字，无可用目标时为空。
	var prompt := interaction_manager.get_interaction_prompt(self, _camera)
	_prompt.visible = not prompt.is_empty()
	_prompt.text = "[E] " + prompt


func _on_room_changed(_room: BRoomData, room_number: int) -> void:
	_camera.rotation.x = 0.0
	_show_feedback("已进入第 %d 间房" % room_number)


func _show_feedback(message: String) -> void:
	_feedback.text = message
	_feedback.show()
	_feedback_timer.start()


func set_monster_locked(locked: bool) -> void:
	$DangerHUD/Warning.visible = locked
