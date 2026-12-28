# 脚本中文名：声音判定盒
# 脚本类型：Logic
# 脚本作用：逐次检查发声请求并立即发布有效事件。
# 创建者：Maluxiye

class_name BSoundArea
extends BDetectionChannel

## 每次有效发声时同步报告事件，位置和强度均已确定。
signal sound_emitted(event: BSoundEvent)


func try_emit(point: Vector3, strength: float = 1.0) -> void:
	# 本次实际强度独立于音频播放音量。
	var value := effective_strength() * strength
	if value > 0.0 and is_finite(value):
		sound_emitted.emit(BSoundEvent.new(target, point, value))
