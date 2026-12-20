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

// =========================================
// MONOGLOW THUNDERSTORM V6
// =========================================

const float PI = 3.14159265359;

const float CLOUD_BOTTOM = 140.0;
const float CLOUD_TOP = 405.0;

const float MAX_DISTANCE = 3000.0;

const int MAX_LIGHTNING = 6;

const vec3 SUN_DIRECTION = vec3(
    -0.52,
    0.78,
    0.35
);

// =========================================
// RANDOM
// =========================================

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

float randomValue(float seed) {

    return hash21(
        vec2(seed, seed * 17.31)
    );
}

// =========================================
// CAMERA
// =========================================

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

// =========================================
// 3D NOISE
// =========================================

float noise3D(vec3 p) {

    return textureLod(
        NoiseVolume,
        p / 32.0,
        0.0
    ).r;
}

vec3 windOffset() {

    float t = Time * CloudSpeed;

    return vec3(
        t * 0.82,
        0.0,
        t * 0.24
    );
}

// =========================================
// VARIABLE CLOUD FORMATIONS
// =========================================

float cloudDensityAt(vec3 position) {

    if (
        position.y <= CLOUD_BOTTOM ||
        position.y >= CLOUD_TOP
    ) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    // Massive storm systems.

    float giantCloud = noise3D(
        p * 0.0028
        + vec3(8.7, 15.3, 3.1)
    );

    // Large cumulonimbus formations.

    float largeCloud = noise3D(
        p * 0.0065
        + vec3(17.4, 4.3, 11.8)
    );

    // Medium rounded cloud formations.

    float mediumCloud = noise3D(
        p * 0.0145
        + vec3(3.7, 18.2, 6.1)
    );

    // Smaller cloud fragments.

    float smallCloud = noise3D(
        p * 0.031
        + vec3(11.3, 7.8, 20.6)
    );

    // Horizontal variation of cloud height.

    vec3 horizontal = vec3(
        p.x,
        0.0,
        p.z
    );

    float heightVariation = noise3D(
        horizontal * 0.005
        + vec3(5.1, 13.8, 9.4)
    );

    float lowerVariation = noise3D(
        horizontal * 0.015
        + vec3(8.2, 2.4, 16.7)
    );

    // Each formation has a different
    // bottom height and total thickness.

    float localBottom =
        148.0
        + heightVariation * 48.0
        + lowerVariation * 27.0;

    float localTop =
        300.0
        + heightVariation * 92.0;

    float height = (
        position.y - localBottom
    ) / (
        localTop - localBottom
    );

    // Rounded cloud floor.

    float underside =
        (mediumCloud - 0.5) * 0.20
        + (smallCloud - 0.5) * 0.10;

    float bottomProfile = smoothstep(
        -0.055,
        0.145,
        height + underside
    );

    float topProfile =
        1.0 - smoothstep(
            0.60,
            1.0,
            height
        );

    float profile =
        bottomProfile * topProfile;

    // Different-sized storm masses.

    float body =
        giantCloud * 0.34
        + largeCloud * 0.30
        + mediumCloud * 0.23
        + smallCloud * 0.13;

    float detail = 0.0;

    if (CloudQuality >= 1) {

        float fineCloud = noise3D(
            p * 0.064
            + vec3(12.1, 3.7, 8.4)
        );

        detail += (
            fineCloud - 0.5
        ) * 0.105;
    }

    if (CloudQuality >= 2) {

        float microCloud = noise3D(
            p * 0.135
            + vec3(6.2, 17.3, 11.6)
        );

        detail += (
            microCloud - 0.5
        ) * 0.055;
    }

    body += detail;

    float threshold = mix(
        0.75,
        0.24,
        CloudDensity
    );

    float mainDensity = smoothstep(
        threshold - 0.10,
        threshold + 0.22,
        body
    );

    // Continuous overcast storm layer.

    float overcast = smoothstep(
        0.55,
        0.95,
        CloudDensity
    );

    float minimumDensity =
        overcast
        * (0.24 + giantCloud * 0.20);

    mainDensity = max(
        mainDensity,
        minimumDensity
    );

    mainDensity *= profile;

    // =====================================
    // LOWER HANGING CLOUD FRAGMENTS
    // =====================================

    float lowerHeight = (
        position.y - 142.0
    ) / 72.0;

    float lowerProfile =
        smoothstep(
            0.0,
            0.25,
            lowerHeight
        )
        * (1.0 - smoothstep(
            0.43,
            1.0,
            lowerHeight
        ));

    float fragmentShape =
        mediumCloud * 0.58
        + smallCloud * 0.42;

    float fragments = smoothstep(
        0.46,
        0.72,
        fragmentShape
    );

    fragments *=
        lowerProfile
        * CloudDensity
        * 0.88;

    float density = max(
        mainDensity,
        fragments
    );

    density *= mix(
        0.70,
        1.12,
        smallCloud
    );

    return clamp(
        density,
        0.0,
        1.0
    );
}

// =========================================
// OPTIMIZED SHADOW DENSITY
// =========================================

float shadowDensity(vec3 position) {

    if (
        position.y <= CLOUD_BOTTOM ||
        position.y >= CLOUD_TOP
    ) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    float a = noise3D(
        p * 0.0065
        + vec3(17.4, 4.3, 11.8)
    );

    float b = noise3D(
        p * 0.0145
        + vec3(3.7, 18.2, 6.1)
    );

    float body = a * 0.60 + b * 0.40;

    float profile =
        smoothstep(
            145.0,
            210.0,
            position.y
        )
        * (1.0 - smoothstep(
            300.0,
            400.0,
            position.y
        ));

    float threshold = mix(
        0.74,
        0.23,
        CloudDensity
    );

    float density = smoothstep(
        threshold - 0.075,
        threshold + 0.27,
        body
    );

    return density * profile;
}

// =========================================
// SUNLIGHT SELF SHADOWING
// =========================================

float sunlightShadow(vec3 position) {

    vec3 direction = normalize(
        SUN_DIRECTION
    );

    float opticalDepth = shadowDensity(
        position + direction * 27.0
    );

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + direction * 61.0
        ) * 0.85;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + direction * 105.0
        ) * 0.55;
    }

    return exp(
        -opticalDepth * 1.65
    );
}

// =========================================
// MULTIPLE LIGHTNING SYSTEM
// =========================================

struct StormFlash {

    vec3 position;

    float strength;

    float radius;

    float seed;
};

StormFlash flashes[MAX_LIGHTNING];

int activeSources() {

    if (CloudQuality == 0) {
        return 3;
    }

    if (CloudQuality == 1) {
        return 4;
    }

    return 6;
}

void prepareLightning() {

    int count = activeSources();

    for (int i = 0; i < MAX_LIGHTNING; i++) {

        flashes[i].strength = 0.0;

        flashes[i].position = vec3(0.0);

        flashes[i].radius = 100.0;

        flashes[i].seed = 0.0;

        if (Lightning == 0 || i >= count) {

            continue;
        }

        float index = float(i);

        // Independent timing for each region.

        float cycle =
            11.0 + randomValue(
                index * 37.8 + 4.1
            ) * 9.0;

        float offset = randomValue(
            index * 81.3 + 7.7
        ) * cycle;

        float localClock = Time + offset;

        float eventID = floor(
            localClock / cycle
        );

        float seed =
            eventID * 17.4
            + index * 154.2;

        float delay = 1.0 + randomValue(
            seed + 5.3
        ) * (cycle - 4.0);

        float t =
            mod(localClock, cycle) - delay;

        if (t < 0.0 || t > 2.5) {

            continue;
        }

        // Smooth illumination and decay.

        float onset = smoothstep(
            0.0,
            0.10,
            t
        );

        float flash = exp(
            -t * 4.3
        );

        float glow = exp(
            -t * 1.65
        ) * 0.36;

        float power =
            0.65 + randomValue(
                seed + 19.3
            ) * 0.55;

        float intensity =
            onset * (flash + glow) * power;

        // Separate sky sectors.

        float sector =
            PI * 2.0 / float(count);

        float angle =
            sector * index
            + sector * randomValue(
                seed + 8.2
            );

        // Near and distant cloud flashes.

        float radiusFromPlayer =
            65.0 + randomValue(
                seed + 17.5
            ) * 400.0;

        float sourceHeight =
            195.0 + randomValue(
                seed + 63.4
            ) * 105.0;

        flashes[i].position = vec3(

            CameraPosition.x
            + cos(angle) * radiusFromPlayer,

            sourceHeight,

            CameraPosition.z
            + sin(angle) * radiusFromPlayer
        );

        flashes[i].strength = clamp(
            intensity,
            0.0,
            1.0
        );

        flashes[i].radius =
            85.0 + randomValue(
                seed + 39.8
            ) * 135.0;

        flashes[i].seed = seed;
    }
}

// =========================================
// LIGHTNING SHADOWS
// =========================================

float lightningVisibility(
    vec3 position,
    vec3 source
) {

    vec3 delta = source - position;

    float distanceToLight = length(
        delta
    );

    float opticalDepth = shadowDensity(
        position + delta * 0.45
    );

    float samples = 1.0;

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + delta * 0.75
        );

        samples += 1.0;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + delta * 0.20
        );

        samples += 1.0;
    }

    opticalDepth /= samples;

    return exp(
        -opticalDepth
        * distanceToLight
        * 0.010
    );
}

// =========================================
// BRANCHING INTERNAL LIGHTNING
// =========================================

float boltNoise(float x, float seed) {

    float i = floor(x);
    float f = fract(x);

    float a = hash21(
        vec2(i, seed)
    );

    float b = hash21(
        vec2(i + 1.0, seed)
    );

    return mix(a, b, f) - 0.5;
}

float branchingBolt(
    vec2 point,
    float seed
) {

    float angle =
        randomValue(seed + 31.5)
        * PI * 2.0;

    float c = cos(angle);

    float s = sin(angle);

    point = mat2(
        c, -s,
        s, c
    ) * point;

    float x = point.x;

    float shape =
        boltNoise(x * 0.044, seed) * 18.0
        + boltNoise(
            x * 0.115,
            seed + 9.4
        ) * 7.5
        + boltNoise(
            x * 0.28,
            seed + 4.1
        ) * 3.0;

    float lengthMask =
        1.0 - smoothstep(
            32.0,
            78.0,
            abs(x)
        );

    float mainDistance = abs(
        point.y - shape
    );

    float core =
        exp(-mainDistance * 0.68)
        * lengthMask;

    float halo =
        exp(-mainDistance * 0.14)
        * lengthMask
        * 0.24;

    // Secondary branch.

    float branchX = x - 6.0;

    float branchPath =
        shape
        + branchX * 0.48
        + boltNoise(
            x * 0.12,
            seed + 27.2
        ) * 6.0;

    float branchMask =
        smoothstep(
            0.0,
            5.0,
            branchX
        )
        * (1.0 - smoothstep(
            25.0,
            55.0,
            branchX
        ));

    float branchDistance = abs(
        point.y - branchPath
    );

    float branch =
        exp(-branchDistance * 0.85)
        * branchMask
        * 0.58;

    // Small opposite branch.

    float otherX = -x - 8.0;

    float otherPath =
        shape
        - otherX * 0.38
        + boltNoise(
            x * 0.18,
            seed + 41.7
        ) * 5.0;

    float otherMask =
        smoothstep(
            0.0,
            4.0,
            otherX
        )
        * (1.0 - smoothstep(
            18.0,
            42.0,
            otherX
        ));

    float otherBranch =
        exp(
            -abs(point.y - otherPath)
            * 0.90
        )
        * otherMask
        * 0.42;

    return core
        + halo
        + branch
        + otherBranch;
}

// =========================================
// MULTIPLE CLOUD ILLUMINATION
// =========================================

vec3 lightningLighting(vec3 position) {

    if (Lightning == 0) {

        return vec3(0.0);
    }

    vec3 result = vec3(0.0);

    int count = activeSources();

    for (int i = 0; i < MAX_LIGHTNING; i++) {

        if (i >= count) {

            break;
        }

        float strength =
            flashes[i].strength;

        if (strength < 0.003) {

            continue;
        }

        vec3 delta =
            position - flashes[i].position;

        float distanceSquared =
            dot(delta, delta);

        float radius =
            flashes[i].radius;

        float radiusSquared =
            radius * radius;

        if (
            distanceSquared
            > radiusSquared * 8.0
        ) {

            continue;
        }

        float visibility =
            lightningVisibility(
                position,
                flashes[i].position
            );

        float direct = exp(
            -distanceSquared
            / (radiusSquared * 0.58)
        );

        float scatter = exp(
            -distanceSquared
            / (radiusSquared * 2.7)
        );

        vec3 whiteLight = vec3(
            0.87,
            0.91,
            1.0
        );

        vec3 blueLight = vec3(
            0.48,
            0.58,
            0.82
        );

        result += whiteLight
            * direct
            * visibility
            * strength
            * 1.35;

        result += blueLight
            * scatter
            * strength
            * (0.17 + visibility * 0.42);
    }

    return min(
        result,
        vec3(1.0)
    );
}

// =========================================
// STORM CLOUD COLORS
// =========================================

vec3 cloudLighting(
    vec3 position,
    float density
) {

    float height = clamp(
        (position.y - CLOUD_BOTTOM)
        / (CLOUD_TOP - CLOUD_BOTTOM),
        0.0,
        1.0
    );

    float shadow = sunlightShadow(
        position
    );

    vec3 deepBlack = vec3(
        0.021,
        0.026,
        0.034
    );

    vec3 charcoal = vec3(
        0.090,
        0.103,
        0.120
    );

    vec3 stormGray = vec3(
        0.235,
        0.252,
        0.280
    );

    vec3 silver = vec3(
        0.51,
        0.54,
        0.59
    );

    vec3 color = mix(
        deepBlack,
        charcoal,
        0.25 + height * 0.65
    );

    color = mix(
        color,
        stormGray,
        shadow * 0.71
    );

    float highlight =
        shadow
        * (1.0 - density)
        * 0.82;

    color = mix(
        color,
        silver,
        highlight
    );

    color *= mix(
        1.16,
        0.69,
        density
    );

    color += lightningLighting(
        position
    );

    return clamp(
        color,
        vec3(0.012),
        vec3(1.0)
    );
}

// =========================================
// VISIBLE INTERNAL LIGHTNING STREAKS
// =========================================

vec3 visibleLightning(
    vec3 origin,
    vec3 ray,
    float opacity
) {

    if (
        Lightning == 0 ||
        opacity < 0.10 ||
        ray.y <= 0.015
    ) {

        return vec3(0.0);
    }

    vec3 result = vec3(0.0);

    int count = activeSources();

    for (int i = 0; i < MAX_LIGHTNING; i++) {

        if (i >= count) {

            break;
        }

        float strength =
            flashes[i].strength;

        if (strength < 0.055) {

            continue;
        }

        vec3 source =
            flashes[i].position;

        float distanceAlongRay =
            (source.y - origin.y)
            / ray.y;

        if (
            distanceAlongRay <= 0.0 ||
            distanceAlongRay > MAX_DISTANCE
        ) {

            continue;
        }

        vec3 projected =
            origin + ray * distanceAlongRay;

        vec2 delta =
            projected.xz - source.xz;

        if (dot(delta, delta) > 10000.0) {

            continue;
        }

        float bolt = branchingBolt(
            delta,
            flashes[i].seed
        );

        float cloudMask = smoothstep(
            0.10,
            0.80,
            opacity
        );

        result += vec3(
            0.79,
            0.88,
            1.0
        ) * bolt
          * strength
          * cloudMask
          * 0.65;
    }

    return result;
}

// =========================================
// MAIN VOLUMETRIC RENDERING
// =========================================

void main() {

    vec3 ray = getViewDirection(
        texCoord
    );

    vec3 origin = CameraPosition;

    if (
        origin.y < CLOUD_BOTTOM &&
        ray.y <= 0.001
    ) {

        fragColor = vec4(0.0);

        return;
    }

    if (
        origin.y > CLOUD_TOP &&
        ray.y >= -0.001
    ) {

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

    float startDistance = max(
        min(a, b),
        0.0
    );

    float endDistance = min(
        max(a, b),
        MAX_DISTANCE
    );

    if (endDistance <= startDistance) {

        fragColor = vec4(0.0);

        return;
    }

    prepareLightning();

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

    // Front-to-back volumetric integration.

    for (int i = 0; i < 32; i++) {

        if (i >= steps) {

            break;
        }

        if (transmission < 0.018) {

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
                    -density * stepSize * 0.059
                );

            vec3 color = cloudLighting(
                position,
                density
            );

            float fog = smoothstep(
                520.0,
                2700.0,
                distanceAlongRay
            );

            color = mix(
                color,
                vec3(0.19, 0.205, 0.235),
                fog * 0.70
            );

            accumulated +=
                color
                * opacity
                * transmission;

            transmission *=
                1.0 - opacity;
        }

        distanceAlongRay += stepSize;
    }

    float alpha =
        1.0 - transmission;

    // Visible cloud-to-cloud streaks.

    accumulated += visibleLightning(
        origin,
        ray,
        alpha
    ) * alpha;

    float horizonFade =
        1.0 - smoothstep(
            2300.0,
            3000.0,
            startDistance
        );

    accumulated = min(
        accumulated,
        vec3(alpha)
    );

    fragColor = vec4(
        accumulated * horizonFade,
        alpha * horizonFade
    );
}
