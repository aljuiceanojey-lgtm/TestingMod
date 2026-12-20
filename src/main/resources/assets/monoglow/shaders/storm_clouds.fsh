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
// MONOGLOW V8 - GREY SUPERSTORM
// =========================================

const float PI = 3.14159265359;

const float CLOUD_BOTTOM = 115.0;
const float CLOUD_TOP = 420.0;

const float MAX_DISTANCE = 3200.0;

const float CELL_SIZE = 135.0;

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
// WIND
// =========================================

vec3 windOffset() {

    float t = Time * CloudSpeed;

    return vec3(
        t * 0.75,
        0.0,
        t * 0.22
    );
}

// =========================================
// MASSIVE CLOUD VOLUME
// =========================================

float cloudDensityAt(vec3 position) {

    if (
        position.y <= CLOUD_BOTTOM ||
        position.y >= CLOUD_TOP
    ) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    // Giant storm formations.

    float giant = noise3D(
        p * 0.0028
        + vec3(8.4, 12.1, 5.6)
    );

    // Large clouds.

    float large = noise3D(
        p * 0.0068
        + vec3(13.7, 4.1, 19.2)
    );

    // Medium cloud masses.

    float medium = noise3D(
        p * 0.0148
        + vec3(3.4, 17.8, 9.3)
    );

    // Smaller rounded fragments.

    float small = noise3D(
        p * 0.032
        + vec3(11.6, 7.4, 21.8)
    );

    float detail = 0.0;

    if (CloudQuality >= 1) {

        detail += (
            noise3D(
                p * 0.067
                + vec3(7.1, 18.3, 4.2)
            ) - 0.5
        ) * 0.13;
    }

    if (CloudQuality >= 2) {

        detail += (
            noise3D(
                p * 0.135
                + vec3(16.7, 2.8, 13.5)
            ) - 0.5
        ) * 0.07;
    }

    // Variable cloud altitude.

    vec3 horizontal = vec3(
        p.x,
        0.0,
        p.z
    );

    float altitude = noise3D(
        horizontal * 0.005
        + vec3(8.8, 4.5, 17.2)
    );

    float bottomVariation = noise3D(
        horizontal * 0.013
        + vec3(11.3, 19.2, 5.6)
    );

    float localBottom =
        130.0
        + altitude * 55.0
        + bottomVariation * 32.0;

    float localTop =
        315.0
        + altitude * 95.0;

    float height = (
        position.y - localBottom
    ) / (
        localTop - localBottom
    );

    // Rounded underside.

    float underside =
        (medium - 0.5) * 0.27
        + (small - 0.5) * 0.13;

    float bottom = smoothstep(
        -0.08,
        0.16,
        height + underside
    );

    float top =
        1.0 - smoothstep(
            0.65,
            1.0,
            height
        );

    float profile = bottom * top;

    float body =
        giant * 0.34
        + large * 0.29
        + medium * 0.23
        + small * 0.14
        + detail;

    float threshold = mix(
        0.57,
        0.27,
        CloudDensity
    );

    float density = smoothstep(
        threshold - 0.14,
        threshold + 0.24,
        body
    );

    // Dense continuous overcast.

    float minimumDensity =
        0.24
        + CloudDensity * 0.25
        + giant * 0.12;

    density = max(
        density,
        minimumDensity
    );

    density *= profile;

    // Lower hanging storm clouds.

    float lowerHeight = (
        position.y - 115.0
    ) / 95.0;

    float lowerProfile =
        smoothstep(
            0.0,
            0.24,
            lowerHeight
        )
        * (1.0 - smoothstep(
            0.48,
            1.0,
            lowerHeight
        ));

    float fragments = smoothstep(
        0.32,
        0.69,
        medium * 0.58
        + small * 0.42
        + detail
    );

    fragments *= lowerProfile * 0.93;

    density = max(
        density,
        fragments
    );

    density *= mix(
        0.77,
        1.12,
        small
    );

    return clamp(
        density,
        0.0,
        1.0
    );
}

// =========================================
// SHADOW DENSITY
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
        p * 0.0068
        + vec3(13.7, 4.1, 19.2)
    );

    float b = noise3D(
        p * 0.0148
        + vec3(3.4, 17.8, 9.3)
    );

    float profile =
        smoothstep(
            120.0,
            195.0,
            position.y
        )
        * (1.0 - smoothstep(
            315.0,
            420.0,
            position.y
        ));

    float shape = a * 0.6 + b * 0.4;

    return (
        0.25 + shape * 0.75
    ) * profile;
}

// =========================================
// NATURAL SELF SHADOWS
// =========================================

float cloudShadow(vec3 position) {

    vec3 direction = normalize(
        vec3(-0.62, 0.80, 0.36)
    );

    float shadow = shadowDensity(
        position + direction * 25.0
    );

    if (CloudQuality >= 1) {

        shadow += shadowDensity(
            position + direction * 59.0
        ) * 0.80;
    }

    if (CloudQuality >= 2) {

        shadow += shadowDensity(
            position + direction * 105.0
        ) * 0.52;
    }

    return exp(
        -shadow * 1.32
    );
}

// =========================================
// MULTIPLE LIGHTNING TIMERS
// =========================================

float lightningTimer(
    vec2 cell,
    out float eventID
) {

    float seed = hash21(
        cell + vec2(12.7, 31.5)
    );

    float cycle = mix(
        9.0,
        19.0,
        seed
    );

    float offset = hash21(
        cell + vec2(37.5, 8.3)
    ) * cycle;

    float clock = Time + offset;

    eventID = floor(clock / cycle);

    float delay = hash21(
        cell + vec2(
            eventID * 7.3,
            eventID * 3.8
        )
    ) * (cycle - 3.0);

    float age =
        mod(clock, cycle) - delay;

    if (
        age < 0.0 ||
        age > 2.5
    ) {

        return 0.0;
    }

    float rise = smoothstep(
        0.0,
        0.12,
        age
    );

    float flash = exp(
        -age * 4.2
    );

    float afterGlow = exp(
        -age * 1.6
    ) * 0.38;

    float power = mix(
        0.75,
        1.15,
        hash21(
            cell + vec2(
                eventID,
                18.4
            )
        )
    );

    return clamp(
        rise
        * (flash + afterGlow)
        * power,
        0.0,
        1.0
    );
}

// =========================================
// INTERNAL LIGHTNING SHADOWS
// =========================================

float lightningShadow(
    vec3 position,
    vec3 source
) {

    vec3 delta = source - position;

    float distanceToLight =
        length(delta);

    float opticalDepth = shadowDensity(
        position + delta * 0.43
    );

    float samples = 1.0;

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + delta * 0.73
        );

        samples += 1.0;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + delta * 0.20
        );

        samples += 1.0;
    }

    return exp(
        -(opticalDepth / samples)
        * distanceToLight
        * 0.012
    );
}

// =========================================
// BRANCHING LIGHTNING
// =========================================

float boltNoise(float x, float seed) {

    float i = floor(x);
    float f = fract(x);

    return mix(
        hash21(vec2(i, seed)),
        hash21(vec2(i + 1.0, seed)),
        f
    ) - 0.5;
}

float boltShape(
    vec3 delta,
    float seed
) {

    float angle = seed * PI * 2.0;

    float c = cos(angle);
    float s = sin(angle);

    vec2 p = mat2(
        c, -s,
        s, c
    ) * delta.xz;

    float x = p.x;

    float path =
        boltNoise(
            x * 0.052,
            seed * 81.0
        ) * 16.0

        + boltNoise(
            x * 0.145,
            seed * 37.0
        ) * 7.0

        + boltNoise(
            x * 0.32,
            seed * 15.0
        ) * 3.0;

    float vertical = boltNoise(
        x * 0.075,
        seed * 63.0
    ) * 13.0;

    float distanceToBolt = length(
        vec2(
            p.y - path,
            delta.y - vertical
        )
    );

    float mask =
        1.0 - smoothstep(
            28.0,
            62.0,
            abs(x)
        );

    float core = exp(
        -distanceToBolt * 0.48
    );

    float glow = exp(
        -distanceToBolt * 0.11
    ) * 0.38;

    float branchX = x - 4.0;

    float branchPath =
        path
        + branchX * 0.52
        + boltNoise(
            x * 0.17,
            seed * 46.0
        ) * 5.0;

    float branchMask =
        smoothstep(
            0.0,
            4.0,
            branchX
        )
        * (1.0 - smoothstep(
            20.0,
            45.0,
            branchX
        ));

    float branchDistance = length(
        vec2(
            p.y - branchPath,
            delta.y - vertical
        )
    );

    float branch =
        exp(-branchDistance * 0.50)
        * branchMask
        * 0.68;

    return (
        core + glow
    ) * mask + branch;
}

// =========================================
// DISTRIBUTED LIGHTNING
// =========================================

vec3 stormLightning(vec3 position) {

    if (Lightning == 0) {

        return vec3(0.0);
    }

    vec3 wind = windOffset();

    vec2 grid = (
        position.xz + wind.xz
    ) / CELL_SIZE;

    vec2 cell = floor(grid);

    vec2 local = fract(grid);

    float eventID;

    float strength = lightningTimer(
        cell,
        eventID
    );

    if (strength < 0.004) {

        return vec3(0.0);
    }

    vec2 eventSeed =
        cell + vec2(
            eventID * 5.4,
            eventID * 11.7
        );

    vec2 randomCenter = vec2(
        hash21(eventSeed + 13.8),
        hash21(eventSeed + 34.1)
    );

    randomCenter =
        0.28 + randomCenter * 0.44;

    vec2 sourceXZ =
        (cell + randomCenter)
        * CELL_SIZE
        - wind.xz;

    float sourceHeight = mix(
        165.0,
        245.0,
        hash21(eventSeed + 48.7)
    );

    vec3 source = vec3(
        sourceXZ.x,
        sourceHeight,
        sourceXZ.y
    );

    vec3 delta = position - source;

    float radius = mix(
        65.0,
        110.0,
        hash21(eventSeed + 71.3)
    );

    float d2 = dot(delta, delta);

    float r2 = radius * radius;

    if (d2 > r2 * 6.0) {

        return vec3(0.0);
    }

    vec2 edge = min(
        local,
        1.0 - local
    );

    float cellFade = smoothstep(
        0.0,
        0.20,
        min(edge.x, edge.y)
    );

    float visibility = lightningShadow(
        position,
        source
    );

    float direct = exp(
        -d2 / (r2 * 0.55)
    );

    float scatter = exp(
        -d2 / (r2 * 2.25)
    );

    vec3 lightningColor = vec3(
        0.89,
        0.94,
        1.0
    );

    vec3 light =
        lightningColor
        * direct
        * visibility
        * 1.55;

    light += vec3(
        0.67,
        0.76,
        0.92
    ) * scatter
      * (0.16 + visibility * 0.46);

    if (
        strength > 0.13 &&
        d2 < 6500.0
    ) {

        float bolt = boltShape(
            delta,
            hash21(eventSeed + 93.4)
        );

        light += vec3(
            0.92,
            0.96,
            1.0
        ) * bolt * 2.4;
    }

    return light
        * strength
        * cellFade;
}

// =========================================
// SOLID GREY CLOUD LIGHTING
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

    float shadow = cloudShadow(
        position
    );

    vec3 darkGray = vec3(
        0.145,
        0.150,
        0.160
    );

    vec3 mediumGray = vec3(
        0.325,
        0.335,
        0.350
    );

    vec3 silverGray = vec3(
        0.550,
        0.565,
        0.585
    );

    vec3 cloudWhite = vec3(
        0.740,
        0.750,
        0.770
    );

    vec3 color = mix(
        darkGray,
        mediumGray,
        0.43 + height * 0.48
    );

    color = mix(
        color,
        silverGray,
        shadow * 0.88
    );

    float highlight =
        shadow
        * (1.0 - density * 0.76);

    color = mix(
        color,
        cloudWhite,
        highlight * 0.72
    );

    color *= mix(
        1.15,
        0.80,
        density
    );

    color += stormLightning(
        position
    );

    return clamp(
        color,
        vec3(0.055),
        vec3(1.0)
    );
}

// =========================================
// OPAQUE STORM BACKGROUND
// =========================================

vec3 stormBackground(vec3 ray) {

    float elevation = clamp(
        ray.y,
        0.0,
        1.0
    );

    return mix(
        vec3(0.245, 0.255, 0.275),
        vec3(0.310, 0.320, 0.335),
        elevation
    );
}

// =========================================
// VOLUMETRIC RAY MARCHING
// =========================================

void main() {

    vec3 ray = getViewDirection(
        texCoord
    );

    vec3 origin = CameraPosition;

    vec3 background = stormBackground(
        ray
    );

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

        fragColor = vec4(
            background,
            1.0
        );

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

    for (int i = 0; i < 32; i++) {

        if (i >= steps) {

            break;
        }

        if (transmission < 0.012) {

            break;
        }

        vec3 position =
            origin
            + ray * distanceAlongRay;

        float density = cloudDensityAt(
            position
        );

        if (density > 0.003) {

            float opacity =
                1.0 - exp(
                    -density * stepSize * 0.065
                );

            vec3 color = cloudLighting(
                position,
                density
            );

            float fog = smoothstep(
                550.0,
                3100.0,
                distanceAlongRay
            );

            color = mix(
                color,
                vec3(0.28, 0.29, 0.31),
                fog * 0.68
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

    vec3 finalColor =
        accumulated
        + background * transmission;

    // Always opaque.
    // No visible vanilla sky or stars.

    fragColor = vec4(
        clamp(
            finalColor,
            vec3(0.0),
            vec3(1.0)
        ),
        1.0
    );
}
