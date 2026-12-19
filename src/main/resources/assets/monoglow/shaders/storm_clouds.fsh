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

const mat2 CLOUD_ROTATION = mat2(
    0.80, -0.60,
    0.60,  0.80
);

// ==========================================
// Lightweight procedural noise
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

float noise2D(vec2 p) {

    vec2 i = floor(p);
    vec2 f = fract(p);

    vec2 u = f * f * (3.0 - 2.0 * f);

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

    return mix(
        mix(a, b, u.x),
        mix(c, d, u.x),
        u.y
    );
}

// ==========================================
// Billowing cloud formations
// ==========================================

float billow(vec2 p) {

    float n = noise2D(p);

    return 1.0 - abs(n * 2.0 - 1.0);
}

float cloudMass(vec2 p) {

    float n = noise2D(p) * 0.54;

    p = CLOUD_ROTATION * p * 2.03
        + vec2(5.7, 12.4);

    n += noise2D(p) * 0.27;

    p = CLOUD_ROTATION * p * 2.07
        + vec2(8.2, 3.1);

    n += noise2D(p) * 0.135;

    if (CloudQuality >= 1) {

        p = CLOUD_ROTATION * p * 2.04;

        n += noise2D(p) * 0.0675;
    }

    if (CloudQuality >= 2) {

        p = CLOUD_ROTATION * p * 2.10;

        n += noise2D(p) * 0.03375;
    }

    return n;
}

// ==========================================
// Camera direction
// ==========================================

vec3 getViewDirection(vec2 uv) {

    vec2 screen = uv * 2.0 - 1.0;

    screen.x *= Resolution.x / Resolution.y;

    float scale = tan(
        radians(CameraFov) * 0.5
    );

    vec3 ray = normalize(
        vec3(screen * scale, 1.0)
    );

    float pitch = radians(CameraPitch);
    float yaw = radians(CameraYaw);

    float cp = cos(pitch);
    float sp = sin(pitch);

    float cy = cos(yaw);
    float sy = sin(yaw);

    ray.yz = mat2(
        cp, sp,
        -sp, cp
    ) * ray.yz;

    ray.xz = mat2(
        cy, -sy,
        sy, cy
    ) * ray.xz;

    return ray;
}

// ==========================================
// Natural internal lightning
// ==========================================

float stormLightning(vec2 p) {

    if (Lightning == 0) {
        return 0.0;
    }

    float cycle = 16.0;

    float eventID = floor(
        Time / cycle
    );

    float delay = 3.0 + hash21(
        vec2(eventID, 82.4)
    ) * 8.0;

    float localTime =
        mod(Time, cycle) - delay;

    if (abs(localTime) > 1.5) {
        return 0.0;
    }

    float angle = hash21(
        vec2(eventID, 37.8)
    ) * PI * 2.0;

    float radius = 0.6 + hash21(
        vec2(eventID, 15.3)
    ) * 1.7;

    vec2 flashCenter = vec2(
        cos(angle),
        sin(angle)
    ) * radius;

    float distanceToFlash = length(
        p - flashCenter
    );

    float mainFlash = exp(
        -abs(localTime) * 7.0
    );

    float afterGlow = exp(
        -abs(localTime - 0.22) * 3.8
    ) * 0.32;

    float spread = exp(
        -distanceToFlash * 0.85
    );

    return (mainFlash + afterGlow)
        * spread;
}

// ==========================================
// Main storm rendering
// ==========================================

void main() {

    float depth = texture(
        DepthTexture,
        texCoord
    ).r;

    // Do not render over terrain or objects.
    if (depth < 0.999999) {
        discard;
    }

    vec3 ray = getViewDirection(texCoord);

    // Skip everything below the horizon.
    if (ray.y <= 0.012) {
        discard;
    }

    float horizon = smoothstep(
        0.012,
        0.15,
        ray.y
    );

    float time = Time
        * CloudSpeed
        * 0.010;

    vec2 sky = ray.xz
        / max(ray.y, 0.085);

    // ======================================
    // Layer 1: Massive upper storm clouds
    // ======================================

    vec2 upperUV = sky * 1.05
        + vec2(time, time * 0.23);

    float upperCloud = cloudMass(
        upperUV + vec2(7.2, 18.6)
    );

    // ======================================
    // Layer 2: Thick middle cloud formations
    // ======================================

    vec2 middleUV = sky * 2.05
        + vec2(
            time * 1.35,
            -time * 0.18
        );

    middleUV += vec2(
        upperCloud * 1.1,
        upperCloud * 0.75
    );

    float middleCloud = cloudMass(
        middleUV
    );

    // ======================================
    // Layer 3: Dark lower cloud fragments
    // ======================================

    float lowerCloud = 0.5;

    if (CloudQuality >= 1) {

        vec2 lowerUV = sky * 3.15
            + vec2(
                time * 1.8,
                time * 0.35
            );

        lowerCloud =
            noise2D(lowerUV) * 0.65
            + billow(lowerUV * 2.1) * 0.35;
    }

    // ======================================
    // Layer 4: Fine cloud texture
    // ======================================

    float detail = 0.0;

    if (CloudQuality >= 2) {

        vec2 detailUV = sky * 6.5
            + vec2(
                time * 1.2,
                -time * 0.5
            );

        detail = (
            billow(detailUV) - 0.5
        ) * 0.065;

        detail += (
            noise2D(detailUV * 2.2) - 0.5
        ) * 0.035;
    }

    // ======================================
    // Combine cloud layers
    // ======================================

    float density =
        upperCloud * 0.47
        + middleCloud * 0.39
        + lowerCloud * 0.14
        + detail;

    float threshold = mix(
        0.60,
        0.265,
        CloudDensity
    );

    float coverage = smoothstep(
        threshold - 0.035,
        threshold + 0.115,
        density
    );

    if (coverage < 0.008) {
        discard;
    }

    // ======================================
    // Simulated depth and shadow
    // ======================================

    float thickness = smoothstep(
        threshold,
        threshold + 0.32,
        density
    );

    float upperShadow = smoothstep(
        0.28,
        0.72,
        upperCloud
    );

    float lowerShadow = smoothstep(
        0.30,
        0.82,
        lowerCloud
    );

    float cloudRidge = clamp(
        middleCloud - upperCloud,
        -0.25,
        0.25
    );

    // ======================================
    // Realistic storm colors
    // ======================================

    vec3 silverEdge = vec3(
        0.47,
        0.49,
        0.52
    );

    vec3 darkGray = vec3(
        0.20,
        0.215,
        0.235
    );

    vec3 charcoal = vec3(
        0.075,
        0.083,
        0.098
    );

    vec3 deepBlack = vec3(
        0.022,
        0.027,
        0.036
    );

    vec3 cloudColor = mix(
        silverEdge,
        darkGray,
        smoothstep(
            0.0,
            0.48,
            thickness
        )
    );

    cloudColor = mix(
        cloudColor,
        charcoal,
        smoothstep(
            0.25,
            0.85,
            thickness
        )
    );

    cloudColor = mix(
        cloudColor,
        deepBlack,
        upperShadow
        * lowerShadow
        * 0.85
    );

    // Subtle cloud highlights.
    cloudColor += vec3(
        cloudRidge * 0.32
    );

    // Darker underneath.
    cloudColor *= mix(
        1.0,
        0.72,
        lowerShadow
    );

    // ======================================
    // Internal lightning
    // ======================================

    float flash = stormLightning(sky);

    vec3 lightningColor = vec3(
        0.82,
        0.87,
        1.0
    );

    cloudColor += lightningColor
        * flash
        * (0.45 + thickness * 0.55);

    // ======================================
    // Atmospheric depth
    // ======================================

    float distanceFog = 1.0
        - smoothstep(
            0.04,
            0.40,
            ray.y
        );

    vec3 distantStorm = vec3(
        0.255,
        0.275,
        0.305
    );

    cloudColor = mix(
        cloudColor,
        distantStorm,
        distanceFog * 0.43
    );

    cloudColor = clamp(
        cloudColor,
        vec3(0.012),
        vec3(0.95)
    );

    float alpha = coverage
        * horizon
        * 0.99;

    fragColor = vec4(
        cloudColor,
        alpha
    );
}
