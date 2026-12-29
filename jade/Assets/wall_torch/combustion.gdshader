// 脚本中文名：挂壁火把火焰着色器
// 脚本类型：Logic
// 脚本作用：沿视线采样三维噪声，绘制动态火焰和底部光晕。
// 创建者：Maluxiye

shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

// 可平铺的三维噪声纹理，用于扭曲火焰轮廓。
uniform sampler3D turbulence : filter_linear, repeat_enable;
// 每支火把的动画时间偏移，单位为秒，避免多支火把同步摆动。
uniform float phase = 0.0;
// 射线的目标采样次数，编辑器可设为 12～64，远处会减少采样。
uniform int slices : hint_range(12, 64, 1) = 48;
// 视线进入火焰包围盒的局部坐标。
varying vec3 entry;
// 从相机指向火焰的局部方向，在片元阶段归一化。
varying vec3 local_view;

void vertex() {
    entry = VERTEX;
    // 将相机空间转换到火焰局部空间，正交投影使用平行视线，透视投影使用相机位置。
    mat4 to_local = inverse(MODELVIEW_MATRIX);
    local_view = PROJECTION_MATRIX[3][3] > 0.5 ?
        (to_local * vec4(0.0,0.0,-1.0,0.0)).xyz : VERTEX-to_local[3].xyz;
}

// 将噪声红色通道从 [0, 1] 映射到 [-1, 1]，使扰动可向两侧偏移。
float flow(vec3 x) {
    return textureLod(turbulence, x, 0.0).r * 2.0 - 1.0;
}

void fragment() {
    // 沿视线穿过火焰的单位方向。
    vec3 ray = normalize(local_view);
    // 包围盒各轴半长，单位为米，需与 Flame 网格尺寸的一半一致。
    vec3 half_box = vec3(0.23,0.25,0.23);
    // 沿射线到各轴出射面的距离，限制分母下限以避免除零。
    vec3 walls = (half_box-sign(ray)*entry) / max(abs(ray),vec3(0.00001));
    // 最先到达的出射面限定了盒内可采样的最大距离。
    float travel = min(walls.x,min(walls.y,walls.z));
    // 射线与竖直圆柱求交的二次项系数，接近竖直时保留下限。
    float a = max(dot(ray.xz,ray.xz),1e-6);
    // 求交方程一次项系数的一半，表示入口在水平射线方向上的投影量。
    float b = dot(ray.xz,entry.xz);
    // 入口到中轴的距离平方减去圆柱半径平方，将采样限制在火焰附近。
    float c = dot(entry.xz,entry.xz) - .182*.182;
    // 判别式为负时射线与圆柱无交点。
    float disc = b*b-a*c;
    // 求交所需的平方根，先截断负值以避免无效运算。
    float w = sqrt(max(disc,0.0));
    // 盒内射线进入圆柱的起始距离，入口已在柱内时取 0。
    float first = max(0.0,(-b-w)/a);
    // 在圆柱和包围盒的出口中取较近的距离作为采样终点。
    float last = min(travel,(-b+w)/a);
    // 一个屏幕像素对应的局部跨度，用来估计火焰在屏幕上的大小。
    float footprint = max(length(dFdx(entry)),length(dFdy(entry)));
    // 采样比例在 0.35～1 之间，火焰占用像素越少，比例越低。
    float quality = mix(.35,1.,smoothstep(0.,.98,.00138/max(footprint,.0001)));
    // 当前射线实际采样次数，至少为 10 次。
    int samples = max(10,int(float(slices)*quality));
    if(disc < 0. || first >= last) { discard; }
    // 相邻采样点沿射线的间距，单位为米。
    float stride = (last-first) / float(samples);
    // 叠加实例偏移后的动画时间，单位为秒。
    float t = TIME + phase;
    // 由像素坐标生成的微小随机偏移因子，减轻分层条纹。
    float jitter = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(0.06711,0.0058388))));
    // 将首个采样点移到以火焰底部为原点的归一化空间。
    vec3 p = (entry + vec3(0.,.198,0.) + ray * (first+stride*(0.48+0.04*jitter))) / .34;
    // 归一化空间中每次采样前进的位移。
    vec3 dp = (ray * stride) / .34;
    // 随时间起伏的高度缩放系数，使火焰产生长短变化。
    float pulse = 0.94 + 0.067*sin(11.1*t) + 0.054*sin(17.47*t) + 0.038*sin(26.9*t);
    // 沿射线累加的火焰密度，用于计算发光强度。
    float fuel = 0.0;
    // 沿射线累加的底部光晕，用于柔化透明度边缘。
    float haze = 0.0;
    for(int i=0;i<samples;i++){
        // 采样点相对火焰底部的归一化高度。
        float h = p.y;
        // 按深度修正后的底部高度，使火焰下缘贴合倾斜的燃烧面。
        float foot = h + 0.235*p.z;
        if(foot > -.038 && h < 1.24 && dot(p.xz,p.xz) < .285) {
            // 按脉动幅度修正的高度，用于计算摆动和收尖程度。
            float y = max(0.0,h)/pulse;
            // 噪声场随时间上升的位移，形成向上流动的效果。
            float lift = t*1.86;
            // 沿上升方向反向平移的噪声采样坐标。
            vec3 q = p*vec3(.43,.31,.43) + vec3(.049*t,-lift*.31,.016*t);
            // 从两个错开的噪声位置取得水平面上的双轴扰动。
            vec2 twist = vec2(flow(q), flow(q+vec3(.38,.73,.11)));
            // 随高度和时间变化的横向偏移，控制火苗摆动方向。
            vec2 wind = vec2(.064*sin(6.7*t-5.0*y)+.051*cos(3.1*t-3.8*y),
                             .037*cos(4.87*t-5.3*y)+.033);
            // 采样点相对弯曲火焰中轴的水平偏移。
            vec2 axis = p.xz - wind*y + twist*(.056 + .173*y);
            // 沿弯曲中轴向上流动的噪声坐标。
            vec3 column = vec3(axis.x,h-lift*.82,axis.y);
            // 低频噪声塑造火焰边缘的大块起伏。
            float rolls = flow(column*vec3(.68,.37,.68) + vec3(.11*t,.15,.21));
            // 高频噪声在大块起伏上叠加细小褶皱。
            float folds = flow((column+vec3(.018*t,-.31*t,0.0))*vec3(1.48,.79,1.48)
                              +vec3(twist.x*.14,rolls*.052,twist.y*.14));
            // 采样点到弯曲中轴的水平距离。
            float r = length(axis);
            // 随高度收窄的火焰半径，仅影响火苗外形。
            float radius = .218 - .215*y + .017*sin(6.0*y+2.0*t);
            // 两层噪声共同产生的边缘偏移量。
            float breaks = (.132+.022*y)*rolls + (.077+.013*y)*folds;
            // 采样点到扰动轮廓的径向余量，正值表示位于火焰内部。
            float edge = radius - r + breaks;
            // 火焰底部和顶部的渐隐权重，防止边缘被生硬截断。
            float burn = smoothstep(-.026,.036,foot) * (1.0-smoothstep(.79,1.24,h));
            burn *= 1.0-smoothstep(.232,.271,length(p.xz))*(1.0-smoothstep(.01,.10,foot));
            // 靠近火焰轮廓内侧时增强亮度，形成高温薄层。
            float sheet = exp(-abs(edge-.022)*36.0);
            // 结合轮廓、高温薄层与噪声得到的局部发光密度。
            float density = smoothstep(-.024,.028,edge) * (.38+.93*sheet+.39*rolls+.3*folds);
            density += 1.24*max(edge-.052,0.0);
            fuel += density * burn;
            haze += exp(-dot(p.xz,p.xz)*12.0-4.8*(h-.22)*(h-.22))
                 * smoothstep(-.035,.07,foot)*(1.0-smoothstep(.39,.53,length(p.xz)));
        }
        p += dp;
    }
    // 按采样间距加权的火焰强度，用来决定颜色和不透明度。
    float intensity = fuel * stride * 14.0;
    // 按采样间距加权的光晕厚度，用于计算底部透明度。
    float veil = haze * stride * .49;
    // 将火焰和光晕的光学厚度转换为 0～1 的不透明度。
    float opacity = clamp(1.0-exp(-intensity*3.9-veil),0.0,1.0);
    if(opacity < .003){ discard; }
    // 随强度从暗红过渡到金黄和白热的火焰颜色。
    vec3 hot = vec3(.87,.027,.002) + vec3(1.01,.134,.001)*smoothstep(.005,.5,intensity);
    hot += vec3(.84,.62,.023)*smoothstep(.26,1.27,intensity);
    hot += vec3(.96,1.07,.51)*smoothstep(.90,2.04,intensity);
    ALBEDO = OUTPUT_IS_SRGB ? pow(hot/(hot+vec3(.75)),vec3(.4545)) : hot;
    ALPHA = opacity;
}
