shader_type spatial;
render_mode cull_disabled;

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
	ALBEDO = texture(photo_atlas, UV).rgb;
	ROUGHNESS = mix(paint_roughness, 0.81, markings);
	METALLIC = 0.0;
	SPECULAR = 0.5;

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
