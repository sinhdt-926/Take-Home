shader_type spatial;
// Chất liệu viên kẹo cel 2 tông tối giản (opaque 1 lớp):
// - Mặt trên sáng tươi + giọt bóng trắng kem & chấm tròn nhỏ ở góc trên-trái.
// - Mặt bên/trước đậm 1 tông ấm áp + vạch ngang bo tròn nhấn sáng ở mặt trước (giống ảnh mẫu).
// - Viền nâu đậm dùng tính năng grow có sẵn của StandardMaterial3D (next_pass).
render_mode unshaded, cull_back, shadows_disabled;

uniform vec4 base_color : source_color = vec4(1.0, 0.812, 0.247, 1.0);
uniform float gloss : hint_range(0.0, 1.0) = 1.0;
uniform float half_size = 0.44;

varying vec3 local_pos;
varying vec3 local_n;

void vertex() {
	local_pos = VERTEX;
	local_n = NORMAL;
}

void fragment() {
	vec3 base = clamp(base_color.rgb, vec3(0.001), vec3(1.0));
	vec3 n = normalize(local_n);
	float h = clamp(local_pos.y / (2.0 * half_size) + 0.5, 0.0, 1.0);

	// 2 tông sạch: mặt trên sáng tươi, thành bên đậm ấm (vàng -> nâu mật ấm, không xỉn xám).
	vec3 top_col = mix(base, vec3(1.0, 0.99, 0.92), 0.08);
	vec3 side_col = pow(base, vec3(1.42)) * 0.78;
	vec3 col = mix(side_col, top_col, smoothstep(0.56, 0.72, n.y));

	// Vạch ngang bo tròn nhỏ nhấn sáng nằm giữa mặt trước giống ảnh mẫu.
	vec2 bar_d = vec2(max(abs(local_pos.x) - 0.16, 0.0), (h - 0.50) * (2.0 * half_size));
	float front_bar = (1.0 - smoothstep(0.026, 0.036, length(bar_d))) * smoothstep(0.55, 0.85, n.z);
	col = mix(col, mix(base, top_col, 0.35), front_bar * 0.78);

	// Giọt bóng hình hạt đậu + chấm tròn nhỏ ở góc trên-trái mặt trên.
	float on_top = smoothstep(0.45, 0.75, n.y);
	vec2 p_tl = local_pos.xz - vec2(-0.175, -0.205);
	vec2 rot_tl = vec2(p_tl.x * 0.866 - p_tl.y * 0.5, p_tl.x * 0.5 + p_tl.y * 0.866);
	float bean = (1.0 - smoothstep(0.76, 1.0, length(rot_tl / vec2(0.135, 0.064)))) * on_top;
	float dot_hi = (1.0 - smoothstep(0.72, 1.0, length((local_pos.xz - vec2(-0.005, -0.265)) / vec2(0.044, 0.036)))) * on_top;

	float highlight = gloss * max(bean * 0.88, dot_hi * 0.82);
	col = mix(col, vec3(1.0, 0.992, 0.92), highlight);

	ALBEDO = col;
}
