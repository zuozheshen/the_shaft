shader_type spatial;
#include "res://assets/art/shaders/cabin_tubes.gdshaderinc"

// 从四壁投影得到的积垢、露底与局部遮蔽。颜色通道是线性数据。
uniform sampler2D seams : filter_linear_mipmap, repeat_disable;
uniform sampler2D worn_paint : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_enable;
instance uniform float spill = 0.0;
varying vec3 point;
varying vec3 plane;

void vertex() {
    point = VERTEX;
    plane = abs(NORMAL);
}

void fragment() {
    vec2 p = plane.z > 0.6 ? point.xy : (plane.x > 0.6 ? point.zy : point.xz);
    vec2 photo_uv = abs(fract(p * vec2(0.211, 0.197) + vec2(0.34, 0.485)) * 2.0 - 1.0);
    float steel = texture(plate, vec2(0.16,0.063) + photo_uv * vec2(0.71,0.62)).g;
    float paint = texture(worn_paint, p * vec2(0.825, 0.412)).r;
    vec3 base = pow(COLOR.rgb, vec3(2.15));
    float grain = clamp((paint - 0.35) * 2.43 + (steel - 0.108) * 3.5, -0.62, 0.61);
    bool lit = UV.x > 3.8;
    bool side = abs(point.x) > abs(point.z);
    vec2 wall = side ? vec2(point.x > 0.0 ? 1.0 : 0.0,1.0) : vec2(point.z > 0.0 ? 1.0 : 0.0,0.0);
    float across = side ? sign(point.x)*point.z : -sign(point.z)*point.x;
    vec2 xy = vec2(512.0 + across * 300.0, 760.0 - point.y * 300.0);
    vec3 mask = texture(seams, 0.5 * (wall + clamp(xy / vec2(1024.0,768.0), vec2(0.005),vec2(0.995)))).rgb;
    // 监控门和灯具的局部原点不同，不共用舱内压痕。
    if (spill > 0.0 || lit || point.y > 2.36) {
        mask = vec3(0.5,0.0,1.0);
    }
    // 凸起的侧面不沿墙面投影，防止筋板、扶手和水平搁板把污渍拖成条纹。
    float facing = side ? plane.x : plane.z;
    mask = mix(vec3(0.5,0.0,1.0), mask, smoothstep(0.38,0.91,facing));
    float runoff = mask.r - 0.5;
    // UV.y 的每两个单位标记一种表面。金属和橡胶不共用油漆的剥落遮罩。
    int finish = int(floor((UV.y + 0.1) * 0.5));
    float bare = finish == 0 ? mask.g * smoothstep(0.014,0.075,base.g) : 0.0;
    float texture_gain = 0.91;
    float rough = 0.625 + 0.22*grain - 0.34*bare;
    float glint = 0.037 + bare*0.23;
    float metal = 0.24*bare;
    if (finish == 1) {
        texture_gain = 0.56;
        rough = 0.315 + 0.19*grain;
        metal = 0.46;
        glint = 0.37;
    } else if (finish == 2) {
        texture_gain = 0.21;
        rough = 0.86;
        glint = 0.003;
    } else if (finish == 3) {
        // 冷轧钢板上的细向纹和两侧卷边。
        float roll = texture(plate,vec2(0.43,0.106) + (p-vec2(0.0,1.11))*vec2(0.32,0.73)).r-0.11;
        grain = grain*0.54 + clamp(roll*2.2,-0.16,0.18);
        rough = 0.48 + 0.27*grain;
        metal = 0.29;
        glint = 0.096;
    } else if (finish == 4) {
        rough = 0.97;
        glint = 0.0;
        texture_gain = 0.35;
    }
    float value = clamp(1.0 + texture_gain*(grain + 1.07*runoff),0.36,1.65);
    vec3 surface = mix(base, vec3(0.34,0.307,0.26),bare) * value * mask.b;
    // 客梯磨砂门的竖向反射带随门扇移动，接缝和门槛附近逐渐暗下去。
    if (spill > 0.0 && abs(point.x) < 0.51 && point.z > 0.0 && point.z < 0.058) {
        float stripe = exp(-34.0*pow(abs(point.x+0.245),2.0));
        float edge = smoothstep(0.41,0.49,abs(point.x));
        surface *= (0.91 + stripe*0.41 - 0.52*edge) * (0.58+0.42*smoothstep(-1.12,-0.6,point.y));
    }
    ALBEDO = lit ? vec3(0.0) : surface;
    EMISSION = lit ? base * (1.0 + grain * 0.44) : surface * spill * (0.53 + 0.52 * smoothstep(-1.06,0.68,point.y));
    ROUGHNESS = clamp(rough - 0.13*runoff,0.20,0.98);
    METALLIC = metal;
    SPECULAR = lit ? 0.0 : (finish == 2 ? 0.19 : 0.39);
    if (!lit && spill == 0.0) {
        EMISSION += glint * tube_reflection(INV_VIEW_MATRIX, VERTEX, NORMAL, VIEW, ROUGHNESS) * mask.b;
    }
}
