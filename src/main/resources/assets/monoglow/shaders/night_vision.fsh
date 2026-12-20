#version 150

uniform sampler2D SceneTexture;
uniform sampler2D DepthTexture;

in vec2 texCoord;

out vec4 fragColor;

void main() {

    float depth = texture(
        DepthTexture,
        texCoord
    ).r;

    // Do not brighten the sky.

    if (depth >= 0.999999) {

        discard;
    }

    vec4 original = texture(
        SceneTexture,
        texCoord
    );

    vec3 color = max(
        original.rgb,
        vec3(0.0)
    );

    float brightness = max(
        max(color.r, color.g),
        color.b
    );

    // Strongest enhancement in dark areas.

    float darkness =
        1.0 - smoothstep(
            0.12,
            0.85,
            brightness
        );

    vec3 enhanced = pow(
        color,
        vec3(0.48)
    );

    enhanced += vec3(
        0.055
    ) * darkness;

    vec3 finalColor = mix(
        color,
        enhanced,
        darkness * 0.94
    );

    fragColor = vec4(
        clamp(
            finalColor,
            vec3(0.0),
            vec3(1.0)
        ),
        original.a
    );
}
