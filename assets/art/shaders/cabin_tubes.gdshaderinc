// 沿反射方向在舱顶求交，光源取自 Canopy 里的两根灯管，轴向为世界 Z。
// 宽度随表面粗糙度和到光源的距离增大，旧灯管的光通量更低。
vec3 tube_reflection(mat4 inv_view, vec3 position, vec3 normal, vec3 view_dir, float rough) {
    vec3 origin = (inv_view * vec4(position, 1.0)).xyz;
    vec3 ray = mat3(inv_view) * reflect(-view_dir, normal);
    float height = 2.372 - origin.y;
    float travel = height / max(ray.y, 0.04);
    vec2 hit = origin.xz + ray.xz * travel - vec2(0.49,-0.414);
    float width = 0.035 + rough*rough * (0.28 + 0.75 * travel);
    vec2 x = (hit.x + vec2(-0.07,0.07)) / width;
    float z = max(abs(hit.y)-0.61,0.0) / width;
    vec2 glow = exp(-1.12*(x*x + z*z));
    float fade = smoothstep(0.035,0.24,ray.y)*smoothstep(0.0,0.15,height);
    return (glow.x*vec3(0.96,1.0,0.99) + glow.y*vec3(0.39,0.35,0.26)) * fade / (1.0+width*5.5);
}
