#version 150

uniform sampler2D CloudTexture;

uniform sampler2D DepthTexture;

in vec2 texCoord;

out vec4 fragColor;

// =========================================
// MONOGLOW MIDNIGHT TEMPEST V7
// SKY COMPOSITE
// =========================================

void main() {

    // Read Minecraft world depth.

    float depth = texture(
        DepthTexture,
        texCoord
    ).r;

    // Protect terrain and depth-writing objects.

    if (depth < 0.999999) {

        discard;
    }

    // Read our reduced-resolution sky.

    vec3 sky = texture(
        CloudTexture,
        texCoord
    ).rgb;

    // Preserve deep blacks.

    sky = max(
        sky,
        vec3(0.0)
    );

    // Subtle contrast adjustment.

    sky = pow(
        sky,
        vec3(1.025)
    );

    // Keep the brightest lightning visible.

    sky = clamp(
        sky,
        vec3(0.0),
        vec3(1.0)
    );

    // Replace vanilla sky pixels.

    fragColor = vec4(
        sky,
        1.0
    );
}
