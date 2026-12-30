// 脚本中文名：白盒地面网格
// 脚本类型：Logic
// 脚本作用：在白盒地面绘制间隔一米的网格，方便估测移动和交互距离。
// 创建者：Maluxiye

shader_type spatial;

void fragment() {
	// 用世界坐标保持一米间距，沿网格线两侧平滑过渡。
	vec2 meters = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 distance_to_line = abs(fract(meters + 0.5) - 0.5);
	vec2 edge = smoothstep(vec2(0.0), vec2(0.015) + fwidth(meters), distance_to_line);
	ALBEDO = mix(vec3(0.28, 0.34, 0.4), vec3(0.57, 0.62, 0.67), min(edge.x, edge.y));
}
