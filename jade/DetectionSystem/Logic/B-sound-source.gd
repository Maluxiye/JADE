# 脚本中文名：声音判定盒（新版）
# 脚本类型：Logic
# 脚本作用：响应独立发声动作并同步提交有效声音。
# 创建者：Maluxiye

class_name BSoundSource
extends BDetectionArea

## 有效发声完成听者采样后通知，参数保留发声瞬间的信息。
signal emitted(event: BSoundPulse)


func _init() -> void:
	channel = &"sound"


func emit_sound(power := 1.0) -> void:
	# 音频音量不影响游戏内声音强度。
	var value := BStrengthRule.scaled(effective_strength(), power)
	if value <= 0.0:
		return
	# 发声时冻结信息，静音请求不排队。
	var event := BSoundPulse.new(component.actor_id, box_id, origin(), value)
	(component as BDetectionComponent).publish(event, collision_layer)
	emitted.emit(event)
