// «Жидкий» блик для кнопки питания (только уровень High).
// Шейдер — маленькая программа для видеокарты: она считает цвет КАЖДОГО пикселя параллельно,
// поэтому такой эффект почти ничего не стоит процессору.
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // размер области в пикселях
uniform float uTime;      // секунды, для движения
uniform float uIntensity; // 0 = выключено, 1 = подключено

out vec4 fragColor;

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;
    vec2 p = uv * 2.0 - 1.0;
    float r = length(p);
    if (r > 1.0) {
        fragColor = vec4(0.0);
        return;
    }

    // Край «дышит» волной — это и даёт ощущение жидкости.
    float a = atan(p.y, p.x);
    float wave = sin(a * 3.0 + uTime * 1.7) * 0.035 + sin(a * 5.0 - uTime * 1.1) * 0.02;
    float rim = smoothstep(0.78 + wave, 1.0, r) * (1.0 - smoothstep(0.97, 1.0, r));

    // Мягкий блик сверху слева, чуть плавает.
    vec2 hl = vec2(-0.32 + 0.05 * sin(uTime * 0.9), -0.48 + 0.04 * cos(uTime * 1.3));
    float spec = pow(max(0.0, 1.0 - length(p - hl) / 0.6), 3.0);

    float rimA = rim * 0.65 * uIntensity;
    float specA = spec * 0.30;
    // Flutter ждёт «предумноженный» цвет: rgb уже умножены на прозрачность.
    vec3 col = vec3(1.0, 0.24, 0.43) * rimA + vec3(1.0) * specA;
    fragColor = vec4(col, clamp(rimA + specA, 0.0, 1.0));
}
