shader_type spatial;
#include "res://assets/art/shaders/cabin_tubes.gdshaderinc"
render_mode cull_disabled;

uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D photo_atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D paint_grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.78;
uniform float grain_strength : hint_range(0.0, 0.2, 0.005) = 0.075;
uniform float grain_tiles_per_meter : hint_range(1.0, 15.0) = 5.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float atlas_region(vec2 uv, vec4 bounds) {
	vec2 outside = max(bounds.xy - uv, uv - bounds.zw);
	return 1.0 - smoothstep(0.0, 0.003, max(outside.x, outside.y));
}

void fragment() {
	// 显示箱左侧印字和下柜铭牌已烘入原 Atlas，保留其原始表面参数。
	float markings = max(
		atlas_region(UV, vec4(0.012, 0.939, 0.054, 0.957)),
		atlas_region(UV, vec4(0.487, 0.902, 0.647, 0.942))
	);
	// 下柜比后装的显示器更旧，保留原照片上的接缝与磨耗。
	vec3 coat = world_position.y > 1.73 ? vec3(0.49, 0.52, 0.56) : vec3(0.88, 0.84, 0.78);
	vec2 panel = world_position.zy;
	float wear = texture(plate, panel*vec2(0.415,0.343)+vec2(0.48,-0.133)).g - 0.105;
	float patina = clamp(wear*3.85,-0.34,0.37);
	vec2 keypad = abs(panel - vec2(-0.231,1.324))-vec2(0.294,0.249);
	float edge = max(keypad.x,keypad.y);
	float recess = (1.0 - 0.54 * exp(-49.0 * abs(edge))) * (1.0 - 0.42 * exp(-36.0 * abs(panel.y - 1.569)));
	ALBEDO = texture(photo_atlas, UV).rgb * mix(coat*(0.96+patina)*recess, vec3(1.0), markings);
	ROUGHNESS = mix(paint_roughness - 0.197 + patina*0.38, 0.81, markings);
	METALLIC = 0.0;
	SPECULAR = 0.35;
	EMISSION = tube_reflection(INV_VIEW_MATRIX,VERTEX,NORMAL,VIEW,ROUGHNESS) * 0.078 * recess;

	// 颗粒按世界米制投射，独立于摄影 Atlas UV 岛的像素密度。
	vec3 world_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 weights = pow(abs(world_normal), vec3(4.0));
	weights /= dot(weights, vec3(1.0));
	vec3 p = world_position * grain_tiles_per_meter;
	vec2 grain_x = texture(paint_grain, p.zy).rg * 2.0 - 1.0;
	vec2 grain_y = texture(paint_grain, p.xz).rg * 2.0 - 1.0;
	vec2 grain_z = texture(paint_grain, p.xy).rg * 2.0 - 1.0;
	vec3 grain = vec3(0.0, grain_x.y, grain_x.x) * weights.x
		+ vec3(grain_y.x, 0.0, grain_y.y) * weights.y
		+ vec3(grain_z, 0.0) * weights.z;
	vec3 tangent_grain = grain - world_normal * dot(world_normal, grain);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * tangent_grain * grain_strength * (1.0 - markings));
}
