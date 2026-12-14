shader_type spatial;
render_mode unshaded;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float edge = max(p.x, p.y);
	float ring = fract(edge * 8.0);
	float ridge = (1.0 - smoothstep(0.13, 0.48, ring)) * smoothstep(0.1, 0.85, edge);
	vec3 metal = vec3(0.026, 0.028, 0.028);
	vec3 recess = vec3(0.008, 0.009, 0.010) + vec3(0.043, 0.044, 0.043) * ridge;
	recess += vec3(0.009, 0.010, 0.010) * (1.0 - UV.y);
	vec3 color = mix(recess, metal, smoothstep(0.83, 0.88, edge));
	float bolts = 1.0 - smoothstep(0.027, 0.048, length(p - vec2(0.88, 0.87)));
	ALBEDO = color * (1.0 - bolts * 0.58);
}
