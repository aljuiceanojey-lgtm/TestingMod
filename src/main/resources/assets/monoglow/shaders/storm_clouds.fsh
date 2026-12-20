#version 150

uniform sampler3D NoiseVolume;

uniform vec2 Resolution;

uniform vec3 CameraPosition;

uniform float CameraYaw;
uniform float CameraPitch;
uniform float CameraFov;

uniform float Time;
uniform float CloudSpeed;
uniform float CloudDensity;

uniform int CloudQuality;
uniform int Lightning;

in vec2 texCoord;

out vec4 fragColor;

const float PI = 3.14159265359;

const float CLOUD_BOTTOM = 185.0;
const float CLOUD_TOP = 315.0;
const float MAX_DISTANCE = 1800.0;

// ========================================
// MONOGLOW VOLUMETRIC STORM V4
// ========================================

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

// ========================================
// CAMERA
// ========================================

vec3 getViewDirection(vec2 uv) {

    vec2 screen = uv * 2.0 - 1.0;

    screen.x *= Resolution.x / Resolution.y;

    float scale = tan(
        radians(CameraFov) * 0.5
    );

    float yaw = radians(CameraYaw);
    float pitch = radians(CameraPitch);

    float cy = cos(yaw);
    float sy = sin(yaw);

    float cp = cos(pitch);
    float sp = sin(pitch);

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

    vec3 up = cross(right, forward);

    return normalize(
        forward
        + right * screen.x * scale
        + up * screen.y * scale
    );
}

// ========================================
// TRUE 3D NOISE
// ========================================

float noise3D(vec3 p) {

    return texture(
        NoiseVolume,
        p / 32.0
    ).r;
}

// ========================================
// LARGE CLOUD FORMATIONS
// ========================================

float baseCloud(vec3 position) {

    vec3 wind = vec3(
        Time * CloudSpeed * 1.15,
        0.0,
        Time * CloudSpeed * 0.32
    );

    vec3 p = position + wind;

    float large = noise3D(
        p * 0.0055
    );

    float medium = noise3D(
        p * 0.011
        + vec3(8.3, 3.1, 12.7)
    );

    float rounded = noise3D(
        p * 0.022
        + vec3(4.7, 11.2, 6.3)
    );

    return large * 0.54
         + medium * 0.30
         + rounded * 0.16;
}

// ========================================
// CLOUD DENSITY FIELD
// ========================================

float cloudDensityAt(vec3 position) {

    float height = (
        position.y - CLOUD_BOTTOM
    ) / (
        CLOUD_TOP - CLOUD_BOTTOM
    );

    if (height <= 0.0 || height >= 1.0) {
        return 0.0;
    }

    float bottomShape = smoothstep(
        0.0,
        0.15,
        height
    );

    float topShape = 1.0 - smoothstep(
        0.60,
        1.0,
        height
    );

    float profile = bottomShape * topShape;

    float base = baseCloud(position);

    float threshold = mix(
        0.70,
        0.30,
        CloudDensity
    );

    float density =
        base
        - threshold
        - (1.0 - profile) * 0.40;

    if (density <= -0.09) {
        return 0.0;
    }

    vec3 detailPosition = position;

    detailPosition.x +=
        Time * CloudSpeed * 1.3;

    detailPosition.z +=
        Time * CloudSpeed * 0.38;

    if (CloudQuality >= 1) {

        float detail = noise3D(
            detailPosition * 0.047
        );

        density += (detail - 0.5) * 0.11;
    }

    if (CloudQuality >= 2) {

        float fine = noise3D(
            detailPosition * 0.092
        );

        density += (fine - 0.5) * 0.055;
    }

    return clamp(
        density * 4.5,
        0.0,
        1.0
    ) * profile;
}

// ========================================
// SELF SHADOW
// ========================================

float cloudShadow(vec3 position) {

    vec3 sunDirection = normalize(
        vec3(-0.55, 0.82, 0.35)
    );

    float shadow = cloudDensityAt(
        position + sunDirection * 25.0
    );

    if (CloudQuality >= 1) {

        shadow += cloudDensityAt(
            position + sunDirection * 55.0
        ) * 0.70;
    }

    if (CloudQuality >= 2) {

        shadow += cloudDensityAt(
            position + sunDirection * 95.0
        ) * 0.45;
    }

    return exp(-shadow * 1.75);
}

// ========================================
// INTERNAL LIGHTNING
// ========================================

float lightningStrength() {

    if (Lightning == 0) {
        return 0.0;
    }

    float cycle = 18.0;

    float eventID = floor(
        Time / cycle
    );

    float delay = 3.0 + hash21(
        vec2(eventID, 57.2)
    ) * 10.0;

    float localTime =
        mod(Time, cycle) - delay;

    if (abs(localTime) > 1.5) {
        return 0.0;
    }

    float flash = exp(
        -abs(localTime) * 6.0
    );

    float afterGlow = exp(
        -abs(localTime - 0.28) * 3.5
    ) * 0.25;

    return flash + afterGlow;
}

vec3 lightningPosition() {

    float eventID = floor(
        Time / 18.0
    );

    float angle = hash21(
        vec2(eventID, 91.3)
    ) * PI * 2.0;

    float distanceFromCamera =
        130.0 + hash21(
            vec2(eventID, 42.8)
        ) * 250.0;

    return vec3(
        CameraPosition.x
            + cos(angle) * distanceFromCamera,

        237.0,

        CameraPosition.z
            + sin(angle) * distanceFromCamera
    );
}

// ========================================
// CLOUD LIGHTING
// ========================================

vec3 cloudLighting(
    vec3 position,
    float density,
    float flash,
    vec3 flashPosition
) {

    float height = clamp(
        (position.y - CLOUD_BOTTOM)
        / (CLOUD_TOP - CLOUD_BOTTOM),
        0.0,
        1.0
    );

    float shadow = cloudShadow(position);

    vec3 dark = vec3(
        0.025,
        0.031,
        0.043
    );

    vec3 charcoal = vec3(
        0.115,
        0.125,
        0.145
    );

    vec3 silver = vec3(
        0.51,
        0.54,
        0.58
    );

    vec3 color = mix(
        dark,
        charcoal,
        shadow
    );

    float highlight =
        shadow
        * (1.0 - density * 0.70)
        * (0.35 + height * 0.65);

    color = mix(
        color,
        silver,
        highlight
    );

    color *= mix(
        0.72,
        1.13,
        height
    );

    if (flash > 0.001) {

        vec3 delta =
            position - flashPosition;

        float attenuation = exp(
            -dot(delta, delta) / 18000.0
        );

        color += vec3(
            0.78,
            0.85,
            1.0
        ) * flash
          * attenuation
          * 0.83;
    }

    return color;
}

// ========================================
// MAIN VOLUMETRIC RAY MARCHING
// ========================================

void main() {

    vec3 ray = getViewDirection(
        texCoord
    );

    vec3 origin = CameraPosition;

    if (origin.y < CLOUD_BOTTOM &&
        ray.y <= 0.001) {

        fragColor = vec4(0.0);
        return;
    }

    if (origin.y > CLOUD_TOP &&
        ray.y >= -0.001) {

        fragColor = vec4(0.0);
        return;
    }

    float safeY = ray.y;

    if (abs(safeY) < 0.0001) {

        safeY = safeY < 0.0
            ? -0.0001
            : 0.0001;
    }

    float a = (
        CLOUD_BOTTOM - origin.y
    ) / safeY;

    float b = (
        CLOUD_TOP - origin.y
    ) / safeY;

    float startDistance =
        max(min(a, b), 0.0);

    float endDistance =
        min(max(a, b), MAX_DISTANCE);

    if (endDistance <= startDistance) {

        fragColor = vec4(0.0);
        return;
    }

    int steps =
        CloudQuality == 0 ? 12 :
        CloudQuality == 1 ? 20 : 32;

    float stepSize = (
        endDistance - startDistance
    ) / float(steps);

    float distanceAlongRay =
        startDistance + stepSize * 0.5;

    float transmission = 1.0;

    vec3 accumulated = vec3(0.0);

    float flash = lightningStrength();

    vec3 flashPosition = vec3(0.0);

    if (flash > 0.001) {

        flashPosition = lightningPosition();
    }

    for (int i = 0; i < 32; i++) {

        if (i >= steps) {
            break;
        }

        if (transmission < 0.025) {
            break;
        }

        vec3 position =
            origin + ray * distanceAlongRay;

        float density = cloudDensityAt(
            position
        );

        if (density > 0.003) {

            float opacity =
                1.0 - exp(
                    -density * stepSize * 0.064
                );

            vec3 color = cloudLighting(
                position,
                density,
                flash,
                flashPosition
            );

            float fog = smoothstep(
                450.0,
                1800.0,
                distanceAlongRay
            );

            color = mix(
                color,
                vec3(0.29, 0.31, 0.34),
                fog * 0.62
            );

            accumulated +=
                color * opacity * transmission;

            transmission *=
                1.0 - opacity;
        }

        distanceAlongRay += stepSize;
    }

    float alpha = 1.0 - transmission;

    float horizonFade = 1.0 - smoothstep(
        1100.0,
        1800.0,
        startDistance
    );

    // Premultiplied color for smooth upscaling.

    fragColor = vec4(
        accumulated * horizonFade,
        alpha * horizonFade
    );
}
