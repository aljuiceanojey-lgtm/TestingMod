#version 150

uniform sampler2D DepthTexture;

uniform vec2 Resolution;

uniform float Time;
uniform float Thickness;
uniform float Speed;
uniform float GlowIntensity;

uniform int AnimationMode;
uniform int SoftGlow;

in vec2 texCoord;

out vec4 fragColor;

const float PI = 3.14159265359;

float itemMask(vec2 uv) {

    if (
        uv.x < 0.0 || uv.x > 1.0 ||
        uv.y < 0.0 || uv.y > 1.0
    ) {
        return 0.0;
    }

    float depth = texture(DepthTexture, uv).r;

    return depth < 0.999999 ? 1.0 : 0.0;
}

float monochrome(vec2 uv) {

    float t = Time * Speed;

    vec2 center = vec2(
        uv.x < 0.5 ? 0.22 : 0.78,
        0.35
    );

    vec2 delta = uv - center;

    delta.x *= Resolution.x / Resolution.y;

    float angle = atan(delta.y, delta.x);

    float wave = dot(uv, vec2(14.0, 11.0));

    if (AnimationMode == 0) {

        return 0.5 + 0.5 * sin(
            angle * 3.0 - t * 2.5
        );
    }

    if (AnimationMode == 1) {

        return 0.5 + 0.5 * sin(t * 2.0);
    }

    if (AnimationMode == 2) {

        float electric =
            sin(wave * 4.0 + t * 8.0)
            + sin(wave * 9.0 - t * 6.0)
            + sin(wave * 15.0 + t * 12.0);

        return pow(abs(electric / 3.0), 0.55);
    }

    if (AnimationMode == 3) {
        return 1.0;
    }

    if (AnimationMode == 4) {
        return 0.0;
    }

    return 0.5 + 0.5 * cos(wave);
}

void main() {

    vec2 pixel = 1.0 / Resolution;

    float centerMask = itemMask(texCoord);

    // Keep original item texture untouched.
    if (centerMask > 0.5) {
        discard;
    }

    float edge = 0.0;
    float bloom = 0.0;

    for (int i = 0; i < 12; i++) {

        float a = float(i) * PI * 2.0 / 12.0;

        vec2 direction = vec2(cos(a), sin(a));

        vec2 offset = direction * pixel;

        edge = max(
            edge,
            itemMask(
                texCoord + offset * Thickness
            )
        );

        if (SoftGlow == 1) {

            bloom += itemMask(
                texCoord + offset *
                (Thickness + 2.0)
            ) * 0.60;

            bloom += itemMask(
                texCoord + offset *
                (Thickness + 4.0)
            ) * 0.30;

            bloom += itemMask(
                texCoord + offset *
                (Thickness + 7.0)
            ) * 0.10;
        }
    }

    bloom /= 12.0;

    if (edge <= 0.0 && bloom <= 0.0) {
        discard;
    }

    float brightness = monochrome(texCoord);

    brightness = smoothstep(
        0.04,
        0.96,
        brightness
    );

    vec3 color = vec3(brightness);

    float glowAlpha =
        clamp(
            bloom * GlowIntensity * 2.0,
            0.0,
            0.85
        );

    float alpha = max(edge, glowAlpha);

    fragColor = vec4(color, alpha);
}
