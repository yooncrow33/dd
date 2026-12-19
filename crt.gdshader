shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

group_uniforms Geometry_And_Bezel;
// 1. 화면 왜곡 (배럴 디스토션)
uniform float curvature : hint_range(0.0, 10.0) = 4.0;
// 모서리 둥글기 및 안티앨리어싱
uniform float corner_radius : hint_range(0.0, 0.2) = 0.03;
uniform float bezel_softness : hint_range(0.001, 0.05) = 0.008;
// 유리 반사광 (Glare)
uniform float glare_strength : hint_range(0.0, 0.5) = 0.08;

group_uniforms Signal_And_Color_Bleed;
// 2. 색수차 (RGB 분리)
uniform float aberration : hint_range(0.0, 0.02) = 0.004;
// 수평 번짐 (아날로그 Composite 열화)
uniform float horizontal_bleed : hint_range(0.0, 4.0) = 1.0;
// 미세 수평 지터 (싱크 떨림)
uniform float jitter_strength : hint_range(0.0, 0.01) = 0.0005;

group_uniforms Bloom_And_Halation;
// 빛 번짐 (블룸)
uniform float bloom_strength : hint_range(0.0, 1.5) = 0.25;
uniform float bloom_radius : hint_range(0.5, 4.0) = 1.8;
uniform float bloom_threshold : hint_range(0.0, 1.0) = 0.4;
// 할레이션 (붉은 유리 산란)
uniform float halation_strength : hint_range(0.0, 1.0) = 0.15;

group_uniforms Scanlines_And_Mask;
// 3. 가변 스캔라인
uniform float scanline_count : hint_range(50.0, 600.0) = 240.0;
uniform float scanline_opacity : hint_range(0.0, 1.0) = 0.3;
uniform float scanline_beam_width : hint_range(0.0, 1.0) = 0.6;
// 아퍼처 그릴 (RGB 형광체 마스크)
uniform float mask_strength : hint_range(0.0, 1.0) = 0.2;
uniform float mask_scale : hint_range(1.0, 4.0) = 1.0;

group_uniforms Noise_And_Flicker;
// 5. 미세 깜빡임
uniform float flicker_strength : hint_range(0.0, 0.1) = 0.015;
// 필름 그레인 / 정적 노이즈
uniform float noise_strength : hint_range(0.0, 0.2) = 0.03;
// 롤링 바 (싱크 험 바)
uniform float rolling_bar_strength : hint_range(0.0, 0.3) = 0.06;
uniform float rolling_bar_speed : hint_range(-2.0, 2.0) = 0.25;

group_uniforms Vignette_And_Grading;
// 4. 비네트
uniform float vignette_strength : hint_range(0.0, 2.0) = 0.6;
// 밝기 / 대비 / 채도 / 감마 보정
uniform float brightness : hint_range(0.5, 2.0) = 1.18;
uniform float contrast : hint_range(0.5, 2.0) = 1.08;
uniform float saturation : hint_range(0.0, 2.0) = 1.08;
uniform float gamma : hint_range(0.5, 2.0) = 1.0;
uniform vec3 color_tint : source_color = vec3(1.0, 0.99, 0.96);

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

vec2 curve_uv(vec2 uv) {
    if (curvature <= 0.0) {
        return uv;
    }
    uv = uv * 2.0 - 1.0;
    vec2 offset = abs(uv.yx) / vec2(curvature);
    uv = uv + uv * offset * offset;
    uv = uv * 0.5 + 0.5;
    return uv;
}

// 수평 번짐 + 색수차 샘플링
vec3 sample_crt_signal(vec2 uv, vec2 px) {
    vec2 center_dist = uv - 0.5;
    vec2 chroma = center_dist * aberration * 2.0;

    float bleed_step = px.x * horizontal_bleed;

    // R, G, B 각각 수평으로 3탭 가중 샘플링
    float r = texture(screen_texture, uv + chroma).r * 0.5
            + texture(screen_texture, uv + chroma + vec2(bleed_step, 0.0)).r * 0.25
            + texture(screen_texture, uv + chroma - vec2(bleed_step, 0.0)).r * 0.25;

    float g = texture(screen_texture, uv).g * 0.6
            + texture(screen_texture, uv + vec2(bleed_step * 0.7, 0.0)).g * 0.2
            + texture(screen_texture, uv - vec2(bleed_step * 0.7, 0.0)).g * 0.2;

    float b = texture(screen_texture, uv - chroma).b * 0.5
            + texture(screen_texture, uv - chroma + vec2(bleed_step, 0.0)).b * 0.25
            + texture(screen_texture, uv - chroma - vec2(bleed_step, 0.0)).b * 0.25;

    return vec3(r, g, b);
}

// 가벼운 8방향 블룸 + 할레이션
vec3 sample_bloom(vec2 uv, vec2 px) {
    vec2 r = px * bloom_radius * 2.5;
    vec3 sum = vec3(0.0);
    sum += texture(screen_texture, uv + vec2( r.x,  0.0)).rgb;
    sum += texture(screen_texture, uv + vec2(-r.x,  0.0)).rgb;
    sum += texture(screen_texture, uv + vec2( 0.0,  r.y)).rgb;
    sum += texture(screen_texture, uv + vec2( 0.0, -r.y)).rgb;
    sum += texture(screen_texture, uv + vec2( r.x,  r.y) * 0.7).rgb;
    sum += texture(screen_texture, uv + vec2(-r.x,  r.y) * 0.7).rgb;
    sum += texture(screen_texture, uv + vec2( r.x, -r.y) * 0.7).rgb;
    sum += texture(screen_texture, uv + vec2(-r.x, -r.y) * 0.7).rgb;
    sum /= 8.0;

    return max(sum - vec3(bloom_threshold), vec3(0.0));
}

// 둥근 모서리 베젤 마스크 (0 = 베젤 바깥, 1 = 화면 안쪽)
float bezel_mask(vec2 uv) {
    vec2 p = abs(uv - 0.5) - vec2(0.5 - corner_radius);
    float dist = length(max(p, 0.0)) + min(max(p.x, p.y), 0.0) - corner_radius;
    return 1.0 - smoothstep(-bezel_softness, bezel_softness, dist);
}

void fragment() {
    vec2 uv = curve_uv(SCREEN_UV);

    float inside = bezel_mask(uv);
    if (inside <= 0.001) {
        COLOR = vec4(0.0, 0.0, 0.0, 1.0);
    } else {
        // 1) 미세 수평 지터
        if (jitter_strength > 0.0) {
            float line = floor(uv.y * scanline_count);
            float j = (hash(vec2(line, floor(TIME * 30.0))) - 0.5) * 2.0;
            // 가끔씩만 살짝 튀도록 임계값 적용
            float spike = step(0.92, hash(vec2(floor(TIME * 12.0), line * 0.1)));
            uv.x += j * jitter_strength * spike;
        }

        // 2) 신호 샘플링 (색수차 + 수평 번짐)
        vec3 color = sample_crt_signal(uv, SCREEN_PIXEL_SIZE);

        // 3) 블룸 & 할레이션 (붉은빛 산란)
        if (bloom_strength > 0.0 || halation_strength > 0.0) {
            vec3 bloom = sample_bloom(uv, SCREEN_PIXEL_SIZE);
            color += bloom * bloom_strength;
            color += vec3(bloom.r * 1.0, bloom.g * 0.35, bloom.b * 0.15) * halation_strength;
        }

        // 4) 밝기 기반 가변 스캔라인
        float luma = dot(color, vec3(0.299, 0.587, 0.114));
        float scan = sin(uv.y * scanline_count * PI * 2.0) * 0.5 + 0.5;
        // 밝은 영역일수록 스캔라인 영향 감소
        float dynamic_opacity = scanline_opacity * (1.0 - clamp(luma * scanline_beam_width, 0.0, 1.0));
        color *= 1.0 - (scan * dynamic_opacity);

        // 5) 아퍼처 그릴 (RGB 형광체 세로 마스크)
        if (mask_strength > 0.0) {
            float slot = mod(floor(FRAGCOORD.x / mask_scale), 3.0);
            vec3 mask = vec3(1.0 - mask_strength);
            if (slot < 1.0) {
                mask.r = 1.0;
            } else if (slot < 2.0) {
                mask.g = 1.0;
            } else {
                mask.b = 1.0;
            }
            color *= mask;
        }

        // 6) 미세 깜빡임 (플리커)
        if (flicker_strength > 0.0) {
            color *= 1.0 + sin(TIME * 60.0) * flicker_strength;
        }

        // 7) 롤링 바 (싱크 험 바)
        if (rolling_bar_strength > 0.0) {
            float bar_pos = fract(uv.y - TIME * rolling_bar_speed);
            float bar = smoothstep(0.0, 0.15, bar_pos) * smoothstep(0.35, 0.15, bar_pos);
            color *= 1.0 + bar * rolling_bar_strength;
        }

        // 8) 정적 노이즈 (필름 그레인)
        if (noise_strength > 0.0) {
            float n = (hash(uv * 500.0 + fract(TIME * 17.3)) - 0.5) * 2.0;
            color += n * noise_strength;
        }

        // 9) 색감 보정 (밝기, 대비, 채도, 감마, 틴트)
        color *= brightness;
        color = (color - 0.5) * contrast + 0.5;
        float gray = dot(color, vec3(0.299, 0.587, 0.114));
        color = mix(vec3(gray), color, saturation);
        color = pow(max(color, vec3(0.0)), vec3(gamma));
        color *= color_tint;

        // 10) 유리 반사광 (좌상단 기준 은은한 글레어)
        if (glare_strength > 0.0) {
            float glare = smoothstep(0.9, 0.0, length(uv - vec2(0.25, 0.18)));
            color += vec3(glare * glare_strength);
        }

        // 11) 비네트 & 베젤 경계 안티앨리어싱
        float vig = uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
        vig = clamp(pow(max(16.0 * vig, 0.0), vignette_strength * 0.4), 0.0, 1.0);
        color *= vig * inside;

        COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
    }
}