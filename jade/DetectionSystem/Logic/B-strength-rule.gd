# 脚本中文名：强度规则
# 脚本类型：Logic
# 脚本作用：统一处理强度乘积、非法值与非零阈值判断。
# 创建者：Maluxiye

class_name BStrengthRule
extends RefCounted

static func scaled(value: float, factor: float) -> float:
	# 负数、溢出和非有限值均视为没有线索。
	var result := value * factor
	return result if value > 0.0 and factor > 0.0 and is_finite(result) else 0.0


static func received(power: float, sensitivity: float, attenuation: float, threshold: float) -> float:
	# 使用未舍入的接收强度比较阈值。
	var value := scaled(scaled(power, sensitivity), attenuation)
	return value if value >= threshold else 0.0
