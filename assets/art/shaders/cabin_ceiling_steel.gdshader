shader_type spatial;
render_mode unshaded;

uniform sampler2D logo_ink : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
    vec2 p = (UV - 0.5) * 3.38;
    vec2 sheet = fract((p + vec2(0.02, 0.35)) / vec2(1.16, 1.54));
    vec2 edge = min(sheet, 1.0 - sheet);
    float seam = smoothstep(0.001, 0.004, min(edge.x, edge.y));
    float rim = smoothstep(0.0, 0.052, min(edge.x, edge.y));
    vec3 base = texture(paint, UV * vec2(1.72, 0.86)).rgb;
    float grain = texture(plate, UV * vec2(0.88, 0.66) + vec2(0.06, 0.058)).g;
    // 灯箱背后的顶板由折射回光照亮，光照沿灯管方向延伸。
    vec2 d = max(abs(p - vec2(0.49, 0.414)) - vec2(0.13, 0.59), vec2(0.0));
    float fill = 0.077 + 0.53 / (1.0 + 15.0 * dot(d, d));
    // 反光罩边缘向顶板漏出窄带漫反射，灯管两侧的亮度不同。
    fill += mix(0.094,0.23,step(0.49,p.x))*exp(-13.0*length(d));
    fill *= 1.0 - 0.67 * smoothstep(1.14, 1.69, max(abs(p.x), abs(p.y)));
    vec3 steel = base * vec3(1.0, 0.91, 0.78) * (0.45 + 4.5 * grain) * fill;
    steel *= mix(0.16, 1.0, seam) * mix(0.69, 1.0, rim);
    vec2 ink_uv = (p - vec2(-0.606, 0.019)) / vec2(0.826, 0.277) + 0.5;
    vec4 ink = texture(logo_ink, clamp(ink_uv, vec2(0.0), vec2(1.0)));
    if (all(greaterThan(ink_uv, vec2(0.0))) && all(lessThan(ink_uv, vec2(1.0)))) {
        steel = mix(steel, vec3(0.005,0.004,0.003), ink.a * clamp(1.2 - 2.1 * grain, 0.45, 0.97));
    }
    // 风口下的积灰和管背的遮光跟随实际盖板位置。
    vec2 grille = max(abs(p-vec2(-0.55,0.555))-vec2(0.313,0.249),vec2(0.0));
    float sleeve = min(abs(p.x+1.107),min(abs(p.x-0.87),abs(p.x-0.937)));
    steel *= 1.0 - 0.62 * exp(-22.0*length(grille));
    steel *= 1.0 - 0.36 * exp(-29.0 * sleeve);
    ALBEDO = steel;
}
