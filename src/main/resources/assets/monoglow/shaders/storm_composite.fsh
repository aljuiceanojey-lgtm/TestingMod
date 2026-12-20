#version 150

uniform sampler2D CloudTexture;
uniform sampler2D DepthTexture;

in vec2 texCoord;

out vec4 fragColor;

void main() {

    float depth = texture(
        DepthTexture,
        texCoord
    ).r;

    // Preserve terrain and solid objects.

    if (depth < 0.999999) {
        discard;
    }

    vec4 cloud = texture(
        CloudTexture,
        texCoord
    );

    if (cloud.a < 0.004) {
        discard;
    }

    fragColor = cloud;
}
