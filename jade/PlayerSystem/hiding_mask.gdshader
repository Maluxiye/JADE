shader_type canvas_item;

// 椭圆半径相对于屏幕半宽、半高，渐变结束后完全不透光。
uniform float clear_radius : hint_range(0.0, 0.95) = 0.52;
uniform float feather : hint_range(0.01, 1.0) = 0.45;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float opacity = smoothstep(clear_radius, min(1.0, clear_radius + feather), radius);
	COLOR = vec4(0.0, 0.0, 0.0, opacity * COLOR.a);
}
