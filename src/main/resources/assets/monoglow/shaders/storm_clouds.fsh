#version 150

uniform sampler2D DepthTexture;

uniform vec2 Resolution;

uniform float Time;
uniform float CameraYaw;
uniform float CameraPitch;
uniform float CameraFov;

uniform float CloudSpeed;
uniform float CloudDensity;

uniform int Lightning;
uniform int CloudQuality;

in vec2 texCoord;

out vec4 fragColor;

const float PI = 3.14159265359;

const mat2 ROTATION = mat2(
    0.80, -0.60,
    0.60,  0.80
);

// ==========================================
// MONOGLOW STORM CLOUDS V3
// ==========================================

float hash21(vec2 p) {

    vec3 p3 = fract(
        vec3(p.xyx) * 0.1031
    );

    p3 += dot(
        p3,
        p3.yzx + 33.33
    );

    return fract(
        (p3.x + p3.y) * p3.z
    );
}

// Smooth noise with analytic derivatives.

vec3 cloudNoise(vec2 p) {

    vec2 i = floor(p);
    vec2 f = fract(p);

    vec2 u = f * f * (3.0 - 2.0 * f);

    vec2 du = 6.0 * f * (1.0 - f);

    float a = hash21(i);

    float b = hash21(
        i + vec2(1.0, 0.0)
    );

    float c = hash21(
        i + vec2(0.0, 1.0)
    );

    float d = hash21(
        i + vec2(1.0, 1.0)
    );

    float k = a - b - c + d;

    float value =
        a
        + (b - a) * u.x
        + (c - a) * u.y
        + k * u.x * u.y;

    vec2 gradient = du * vec2(
        b - a + k * u.y,
        c - a + k * u.x
    );

    return vec3(
        value,
        gradient
    );
}

// ==========================================
// CAMERA
// ==========================================

vec3 getViewDirection(vec2 uv) {

    vec2 screen = uv * 2.0 - 1.0;

    screen.x *= Resolution.x / Resolution.y;

    float scale = tan(
        radians(CameraFov) * 0.5
    );

    float pitch = radians(CameraPitch);
    float yaw = radians(CameraYaw);

    float cp = cos(pitch);
    float sp = sin(pitch);

    float cy = cos(yaw);
    float sy = sin(yaw);

    vec3 forward = vec3(
        -sy * cp,
        -sp,
        cy * cp
    );

    vec3 right = vec3(
        -cy,
        0.0,
        -sy
    );

    vec3 up = cross(
        right,
        forward
    );

    return normalize(
        forward
        + right * screen.x * scale
        + up * screen.y * scale
    );
}

// ==========================================
// LIGHTNING INSIDE CLOUDS
// ==========================================

float lightningEffect(vec2 p) {

    if (Lightning == 0) {
        return 0.0;
    }

    float cycle = 17.0;

    float eventID = floor(
        Time / cycle
    );

    float delay = 3.0 + hash21(
        vec2(eventID, 17.4)
    ) * 9.0;

    float localTime =
        mod(Time, cycle) - delay;

    if (abs(localTime) > 1.4) {
        return 0.0;
    }

    float angle = hash21(
        vec2(eventID, 93.7)
    ) * PI * 2.0;

    float radius = 0.8 + hash21(
        vec2(eventID, 71.2)
    ) * 2.0;

    vec2 center = vec2(
        cos(angle),
        sin(angle)
    ) * radius;

    vec2 delta = p - center;

    float illumination = exp(
        -dot(delta, delta) * 0.55
    );

    float flash = exp(
        -abs(localTime) * 6.5
    );

    float afterGlow = exp(
        -abs(localTime - 0.24) * 3.0
    ) * 0.23;

    return illumination
        * (flash + afterGlow);
}

// ==========================================
// CLOUD VOLUME SAMPLE
// ==========================================

vec4 sampleCloud(
    vec2 p,
    float height,
    float time
) {

    vec2 wind = vec2(
        time,
        time * 0.22
    );

    vec2 baseUV =
        p * 0.78
        + wind
        + vec2(7.4, 15.8);

    vec3 base = cloudNoise(
        baseUV
        + vec2(
            height * 0.20,
            height * 0.12
        )
    );

    vec2 middleUV =
        ROTATION * p * 1.83
        + wind * 1.25
        + vec2(12.3, 6.7)
        + height * vec2(0.38, -0.27);

    vec3 middle = cloudNoise(
        middleUV
    );

    float density =
        base.x * 0.62
        + middle.x * 0.38;

    vec2 gradient =
        base.yz * 0.62 * 0.78
        + transpose(ROTATION)
        * middle.yz * 0.38 * 1.83;

    if (CloudQuality >= 1) {

        vec2 detailUV =
            p * 4.15
            + wind * 1.42
            + height * vec2(
                0.63,
                0.31
            );

        vec3 detail = cloudNoise(
            detailUV
        );

        density +=
            (detail.x - 0.5) * 0.18;

        gradient +=
            detail.yz * 0.18 * 4.15;
    }

    if (CloudQuality >= 2) {

        vec2 fineUV =
            ROTATION * p * 8.2
            + wind * 1.5
            - height * 0.55;

        vec3 fine = cloudNoise(
            fineUV
        );

        density +=
            (fine.x - 0.5) * 0.065;

        gradient +=
            transpose(ROTATION)
            * fine.yz * 0.065 * 8.2;
    }

    // Rounded vertical cloud profile.

    float vertical = height * 2.0 - 1.0;

    float profile = sqrt(
        max(
            0.0,
            1.0 - vertical * vertical
        )
    );

    float threshold = mix(
        0.64,
        0.26,
        CloudDensity
    );

    float mass =
        density
        - threshold
        - (1.0 - profile) * 0.32;

    float opacity = smoothstep(
        -0.035,
        0.145,
        mass
    );

    // Approximate surface normal.

    vec3 normal = normalize(
        vec3(
            -gradient.x,
            vertical * 0.65 - 0.15,
            -gradient.y
        )
    );

    vec3 lightDirection = normalize(
        vec3(
            -0.52,
            0.75,
            0.41
        )
    );

    float diffuse = clamp(
        dot(normal, lightDirection)
            * 0.5 + 0.5,
        0.0,
        1.0
    );

    float thickness = smoothstep(
        0.0,
        0.32,
        mass
    );

    vec3 silver = vec3(
        0.48,
        0.50,
        0.53
    );

    vec3 gray = vec3(
        0.19,
        0.205,
        0.225
    );

    vec3 charcoal = vec3(
        0.065,
        0.073,
        0.087
    );

    vec3 deepBlack = vec3(
        0.022,
        0.027,
        0.035
    );

    vec3 color = mix(
        silver,
        gray,
        thickness
    );

    color = mix(
        color,
        charcoal,
        smoothstep(
            0.20,
            0.90,
            thickness
        )
    );

    color = mix(
        color,
        deepBlack,
        thickness
            * (1.0 - height)
            * 0.78
    );

    // Simulated rounded cloud lighting.

    color *= 0.55 + diffuse * 0.85;

    color += vec3(
        0.16,
        0.17,
        0.19
    ) * pow(diffuse, 3.0)
      * (1.0 - thickness * 0.65);

    // Darker cloud underside.

    color *= mix(
        0.66,
        1.12,
        height
    );

    return vec4(
        color,
        opacity
    );
}

// ==========================================
// MAIN CLOUD RENDERER
// ==========================================

void main() {

    float depth = texture(
        DepthTexture,
        texCoord
    ).r;

    // Skip terrain and solid objects.

    if (depth < 0.999999) {
        discard;
    }

    vec3 ray = getViewDirection(
        texCoord
    );

    if (ray.y <= 0.018) {
        discard;
    }

    float horizon = smoothstep(
        0.018,
        0.17,
        ray.y
    );

    float time =
        Time * CloudSpeed * 0.009;

    vec2 sky = ray.xz
        / max(ray.y, 0.085);

    // Performance-based volume samples.

    int steps =
        CloudQuality == 0 ? 3 :
        CloudQuality == 1 ? 5 : 7;

    vec3 accumulatedColor = vec3(0.0);

    float accumulatedAlpha = 0.0;

    float flash = lightningEffect(
        sky
    );

    // Front-to-back cloud compositing.

    for (int i = 0; i < 7; i++) {

        if (i >= steps) {
            break;
        }

        if (accumulatedAlpha > 0.985) {
            break;
        }

        float height =
            (float(i) + 0.5)
            / float(steps);

        // Different height and projection
        // for each cloud volume slice.

        float layerHeight = mix(
            1.15,
            1.85,
            height
        );

        vec2 position =
            sky * layerHeight;

        vec4 cloud = sampleCloud(
            position,
            height,
            time
        );

        if (cloud.a < 0.005) {
            continue;
        }

        float opacity = 1.0 - exp(
            -cloud.a
            * 5.5
            / float(steps)
        );

        vec3 color = cloud.rgb;

        // Internal lightning illumination.

        color += vec3(
            0.73,
            0.81,
            0.96
        ) * flash
          * (0.38 + height * 0.62);

        float contribution =
            (1.0 - accumulatedAlpha)
            * opacity;

        accumulatedColor +=
            color * contribution;

        accumulatedAlpha += contribution;
    }

    if (accumulatedAlpha < 0.01) {
        discard;
    }

    vec3 finalColor =
        accumulatedColor
        / accumulatedAlpha;

    // Atmospheric distance.

    float distanceFog =
        1.0 - smoothstep(
            0.045,
            0.40,
            ray.y
        );

    vec3 distantCloud = vec3(
        0.27,
        0.29,
        0.32
    );

    finalColor = mix(
        finalColor,
        distantCloud,
        distanceFog * 0.42
    );

    finalColor = clamp(
        finalColor,
        vec3(0.012),
        vec3(0.96)
    );

    fragColor = vec4(
        finalColor,
        accumulatedAlpha * horizon
    );
}
