shader_type spatial;
render_mode unshaded;

// 监控仍按低清采样。文字层在 CRT 视频效果之后合成。
uniform sampler2D feed_texture : source_color, filter_nearest, repeat_disable;
uniform sampler2D dialogue_texture : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform float curvature : hint_range(0.0, 0.03) = 0.015;
uniform float scanline_strength : hint_range(0.0, 0.08) = 0.04;
uniform float vignette_strength : hint_range(0.0, 0.15) = 0.08;
uniform float brightness : hint_range(0.9, 1.1) = 1.0;

void fragment() {
    vec2 centered = UV * 2.0 - 1.0;
    vec2 feed_uv = 0.5 + centered * 0.5 *
        (1.0 + clamp(curvature, 0.0, 0.03) * dot(centered, centered));
    vec3 feed = texture(feed_texture, clamp(feed_uv, vec2(0.0), vec2(1.0))).rgb;
    float inside = step(0.0, feed_uv.x) * step(feed_uv.x, 1.0) *
        step(0.0, feed_uv.y) * step(feed_uv.y, 1.0);
    float line_y = feed_uv.y * 240.0;
    // 缩小时先衰减扫描线，避免接近屏幕采样极限时产生摩尔纹。
    float line_visibility = 1.0 - smoothstep(0.25, 0.75, fwidth(line_y));
    float line_darkening = (0.5 + 0.5 * cos(line_y * 6.2831853)) *
        clamp(scanline_strength, 0.0, 0.08) * line_visibility;
    float edge_darkening = clamp(dot(centered, centered) * 0.5, 0.0, 1.0) *
        clamp(vignette_strength, 0.0, 0.15);
    vec3 video = feed * inside * (1.0 - line_darkening) * (1.0 - edge_darkening) *
        clamp(brightness, 0.9, 1.1);
    // 玻璃反射只落在视频上沿，字幕按原像素最后合成。
    vec2 glint = UV - vec2(0.689, 0.075) + VIEW.xy*0.083;
    glint.y += 0.13 * glint.x - 0.27 * glint.x * glint.x;
    float pair = abs(abs(glint.y) - 0.013);
    float tubes = (1.0 - smoothstep(0.105, 0.152, abs(glint.x))) *
        (1.0 - smoothstep(0.001, 0.009, pair));
    float glass = 0.051 * tubes + 0.014 * exp(-dot(glint * vec2(4.0, 8.5), glint * vec2(4.0, 8.5)));
    vec2 rim = min(UV,1.0-UV);
    video *= 1.0-0.46*exp(-109.0*min(rim.x,rim.y));
    video += vec3(0.92, 0.975, 1.0) * (glass + 0.0026) * inside;
    vec4 dialogue = texture(dialogue_texture, UV);
    ALBEDO = mix(video, dialogue.rgb, dialogue.a);
}
