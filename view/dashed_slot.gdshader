shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ô khay: nền mờ + viền nét đứt quanh mép (vẽ trên PlaneMesh, UV 0..1).

uniform vec4 fill_color : source_color = vec4(0.97, 0.75, 0.82, 0.35);
uniform vec4 line_color : source_color = vec4(0.78, 0.33, 0.48, 1.0);
uniform float line_width = 0.06;  // bề dày viền (theo UV)
uniform float inset = 0.06;       // khoảng lùi viền vào trong mép ô
uniform float dashes = 5.0;       // số nét trên mỗi cạnh

void fragment() {
	vec2 uv = (UV - inset) / (1.0 - 2.0 * inset);
	vec2 d = min(uv, 1.0 - uv);               // khoảng cách tới mép gần nhất theo từng trục
	bool inside = all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)));
	float edge = min(d.x, d.y);
	// Đi dọc cạnh ngang thì dùng uv.x, cạnh dọc thì uv.y; lệch nửa nét để góc luôn có nét.
	float along = d.y < d.x ? uv.x : uv.y;
	float dash = step(0.5, fract(along * dashes + 0.25));
	vec4 c = fill_color;
	if (inside && edge < line_width / (1.0 - 2.0 * inset) && dash > 0.5) {
		c = line_color;
	} else if (!inside) {
		c.a = 0.0;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
