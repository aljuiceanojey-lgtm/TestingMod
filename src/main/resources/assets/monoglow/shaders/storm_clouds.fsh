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
// MONOGLOW MIDNIGHT TEMPEST V7
// =========================================

const float PI = 3.14159265359;

const float CLOUD_BOTTOM = 145.0;
const float CLOUD_TOP = 410.0;

const float MAX_DISTANCE = 3000.0;

const float STORM_CELL_SIZE = 155.0;

// =========================================
// RANDOM FUNCTIONS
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
// MIDNIGHT SKY
// =========================================

vec3 midnightSky(vec3 direction) {

    float elevation = clamp(
        direction.y,
        0.0,
        1.0
    );

    vec3 horizonColor = vec3(
        0.025,
        0.030,
        0.045
    );

    vec3 zenithColor = vec3(
        0.001,
        0.002,
        0.005
    );

    return mix(
        horizonColor,
        zenithColor,
        smoothstep(
            0.0,
            0.55,
            elevation
        )
    );
}

// =========================================
// PROCEDURAL STARS
// =========================================

float starHash(vec3 p) {

    p = fract(
        p * vec3(
            0.1031,
            0.1030,
            0.0973
        )
    );

    p += dot(
        p,
        p.yxz + 33.33
    );

    return fract(
        (p.x + p.y) * p.z
    );
}

vec3 starLayer(
    vec3 direction,
    float scale,
    float threshold,
    float radius,
    float brightness,
    float offset
) {

    vec3 p = direction * scale
        + vec3(offset);

    vec3 cell = floor(p);

    vec3 local = fract(p) - 0.5;

    float seed = starHash(cell);

    if (seed < threshold) {

        return vec3(0.0);
    }

    vec3 center = vec3(
        starHash(cell + 12.1),
        starHash(cell + 27.8),
        starHash(cell + 54.3)
    ) * 0.54 - 0.27;

    float distanceToStar = length(
        local - center
    );

    float size = radius * (
        0.65 + seed * 0.55
    );

    float core = 1.0 - smoothstep(
        size * 0.10,
        size,
        distanceToStar
    );

    float halo = 1.0 - smoothstep(
        0.0,
        size * 2.2,
        distanceToStar
    );

    float twinkle =
        0.86 + 0.14 * sin(
            Time * (
                0.65 + seed * 1.2
            )
            + seed * 164.0
        );

    vec3 coldWhite = vec3(
        0.79,
        0.87,
        1.0
    );

    vec3 warmWhite = vec3(
        1.0,
        0.965,
        0.89
    );

    vec3 color = mix(
        coldWhite,
        warmWhite,
        starHash(cell + 71.8)
    );

    return color
        * (core + halo * 0.22)
        * brightness
        * twinkle;
}

vec3 renderStars(vec3 direction) {

    if (direction.y < 0.025) {

        return vec3(0.0);
    }

    vec3 stars = vec3(0.0);

    // Small distant stars.

    stars += starLayer(
        direction,
        105.0,
        0.91,
        0.15,
        0.75,
        3.7
    );

    // Medium stars.

    stars += starLayer(
        direction,
        63.0,
        0.94,
        0.15,
        1.0,
        18.3
    );

    // Bright stars.

    stars += starLayer(
        direction,
        35.0,
        0.965,
        0.12,
        1.15,
        51.7
    );

    float fade = smoothstep(
        0.025,
        0.22,
        direction.y
    );

    return stars * fade;
}

// =========================================
// CLOUD MOVEMENT
// =========================================

vec3 windOffset() {

    float t =
        Time * CloudSpeed;

    return vec3(
        t * 0.78,
        0.0,
        t * 0.23
    );
}

// =========================================
// CLOUD COVERAGE
// =========================================

float stormCoverage(vec3 position) {

    vec3 p = position + windOffset();

    vec3 horizontal = vec3(
        p.x,
        0.0,
        p.z
    );

    float giant = noise3D(
        horizontal * 0.0032
        + vec3(4.7, 13.2, 8.6)
    );

    float medium = noise3D(
        horizontal * 0.0085
        + vec3(12.6, 5.3, 21.4)
    );

    float coverage =
        giant * 0.68
        + medium * 0.32;

    float threshold = mix(
        0.76,
        0.245,
        CloudDensity
    );

    return smoothstep(
        threshold - 0.045,
        threshold + 0.095,
        coverage
    );
}

// =========================================
// VOLUMETRIC CLOUD DENSITY
// =========================================

float cloudDensityAt(vec3 position) {

    if (
        position.y <= CLOUD_BOTTOM ||
        position.y >= CLOUD_TOP
    ) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    float coverage = stormCoverage(
        position
    );

    if (coverage < 0.005) {

        return 0.0;
    }

    // Giant storm clouds.

    float giant = noise3D(
        p * 0.0031
        + vec3(5.7, 7.3, 12.4)
    );

    // Large rounded clouds.

    float large = noise3D(
        p * 0.0078
        + vec3(14.7, 3.2, 9.1)
    );

    // Medium cloud bodies.

    float medium = noise3D(
        p * 0.016
        + vec3(21.4, 7.2, 15.6)
    );

    // Small fragments.

    float small = noise3D(
        p * 0.034
        + vec3(3.1, 17.6, 8.8)
    );

    float detail = 0.0;

    if (CloudQuality >= 1) {

        detail += (
            noise3D(
                p * 0.068
                + vec3(8.6, 9.1, 18.4)
            ) - 0.5
        ) * 0.12;
    }

    if (CloudQuality >= 2) {

        detail += (
            noise3D(
                p * 0.145
                + vec3(17.2, 3.8, 9.5)
            ) - 0.5
        ) * 0.065;
    }

    // Variable cloud altitude.

    vec3 horizontal = vec3(
        p.x,
        0.0,
        p.z
    );

    float heightNoise = noise3D(
        horizontal * 0.0058
        + vec3(6.3, 17.4, 12.9)
    );

    float localBottom =
        155.0 + heightNoise * 55.0;

    float localTop =
        300.0 + heightNoise * 95.0;

    float height = (
        position.y - localBottom
    ) / (
        localTop - localBottom
    );

    float irregularBottom =
        (medium - 0.5) * 0.24
        + (small - 0.5) * 0.13;

    float bottomProfile = smoothstep(
        -0.065,
        0.16,
        height + irregularBottom
    );

    float topProfile =
        1.0 - smoothstep(
            0.58,
            1.0,
            height
        );

    float profile =
        bottomProfile * topProfile;

    float shape =
        giant * 0.33
        + large * 0.31
        + medium * 0.23
        + small * 0.13
        + detail;

    float threshold = mix(
        0.67,
        0.26,
        CloudDensity
    );

    float body = smoothstep(
        threshold - 0.13,
        threshold + 0.24,
        shape
    );

    float overcast = smoothstep(
        0.60,
        1.0,
        CloudDensity
    );

    body = max(
        body,
        overcast * 0.32
    );

    body *= profile;

    // Small lower hanging clouds.

    float lowerHeight = (
        position.y - 145.0
    ) / 75.0;

    float lowerProfile =
        smoothstep(
            0.0,
            0.24,
            lowerHeight
        )
        * (1.0 - smoothstep(
            0.50,
            1.0,
            lowerHeight
        ));

    float fragments =
        smoothstep(
            0.45,
            0.73,
            medium * 0.55
            + small * 0.45
        );

    fragments *=
        lowerProfile
        * 0.78
        * CloudDensity;

    float density = max(
        body,
        fragments
    );

    density *= coverage;

    density *= mix(
        0.72,
        1.16,
        small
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
        p * 0.0078
        + vec3(14.7, 3.2, 9.1)
    );

    float b = noise3D(
        p * 0.016
        + vec3(21.4, 7.2, 15.6)
    );

    float profile =
        smoothstep(
            150.0,
            220.0,
            position.y
        )
        * (1.0 - smoothstep(
            300.0,
            405.0,
            position.y
        ));

    float shape =
        a * 0.60 + b * 0.40;

    return smoothstep(
        0.22,
        0.68,
        shape
    ) * profile * CloudDensity;
}

// =========================================
// MOONLIGHT SHADOWING
// =========================================

float moonlightShadow(vec3 position) {

    vec3 lightDirection = normalize(
        vec3(-0.52, 0.84, 0.31)
    );

    float shadow = shadowDensity(
        position + lightDirection * 28.0
    );

    if (CloudQuality >= 1) {

        shadow += shadowDensity(
            position + lightDirection * 63.0
        ) * 0.78;
    }

    if (CloudQuality >= 2) {

        shadow += shadowDensity(
            position + lightDirection * 110.0
        ) * 0.52;
    }

    return exp(
        -shadow * 1.25
    );
}

// =========================================
// INDEPENDENT LIGHTNING REGIONS
// =========================================

float flashTiming(
    vec2 cell,
    out float eventID
) {

    float seed = hash21(
        cell + vec2(17.3, 5.1)
    );

    float cycle = mix(
        8.0,
        20.0,
        seed
    );

    float offset = hash21(
        cell + vec2(31.2, 19.7)
    ) * cycle;

    float clock = Time + offset;

    eventID = floor(
        clock / cycle
    );

    float delay = hash21(
        cell + vec2(
            eventID * 3.4,
            eventID * 7.3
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

    float mainFlash = exp(
        -age * 4.1
    );

    float afterGlow = exp(
        -age * 1.55
    ) * 0.36;

    float power = mix(
        0.72,
        1.20,
        hash21(
            cell + vec2(
                eventID,
                49.7
            )
        )
    );

    return clamp(
        rise
        * (mainFlash + afterGlow)
        * power,
        0.0,
        1.0
    );
}

// =========================================
// LIGHTNING BLOCKING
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

    float count = 1.0;

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + delta * 0.75
        );

        count += 1.0;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + delta * 0.20
        );

        count += 1.0;
    }

    opticalDepth /= count;

    return exp(
        -opticalDepth
        * distanceToLight
        * 0.011
    );
}

// =========================================
// PROCEDURAL LIGHTNING BRANCHES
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

    float angle =
        seed * PI * 2.0;

    float c = cos(angle);
    float s = sin(angle);

    vec2 p = mat2(
        c, -s,
        s, c
    ) * delta.xz;

    float x = p.x;

    float path =
        boltNoise(
            x * 0.055,
            seed * 71.0
        ) * 17.0

        + boltNoise(
            x * 0.15,
            seed * 37.0
        ) * 7.0

        + boltNoise(
            x * 0.33,
            seed * 15.0
        ) * 3.0;

    float yPath =
        boltNoise(
            x * 0.07,
            seed * 94.0
        ) * 15.0;

    float distanceToBolt = length(
        vec2(
            p.y - path,
            delta.y - yPath
        )
    );

    float mask =
        1.0 - smoothstep(
            33.0,
            68.0,
            abs(x)
        );

    float core = exp(
        -distanceToBolt * 0.54
    );

    float halo = exp(
        -distanceToBolt * 0.12
    ) * 0.34;

    float branchX = x - 4.0;

    float branchPath =
        path
        + branchX * 0.55
        + boltNoise(
            x * 0.17,
            seed * 53.0
        ) * 6.0;

    float branchMask =
        smoothstep(
            0.0,
            5.0,
            branchX
        )
        * (1.0 - smoothstep(
            20.0,
            48.0,
            branchX
        ));

    float branchDistance = length(
        vec2(
            p.y - branchPath,
            delta.y - yPath
        )
    );

    float branch =
        exp(-branchDistance * 0.48)
        * branchMask
        * 0.65;

    return (
        core + halo
    ) * mask + branch;
}

// =========================================
// DISTRIBUTED LIGHTNING
// =========================================

vec3 stormLightning(
    vec3 position
) {

    if (Lightning == 0) {

        return vec3(0.0);
    }

    vec3 wind = windOffset();

    vec2 stormPosition =
        position.xz + wind.xz;

    vec2 grid =
        stormPosition / STORM_CELL_SIZE;

    vec2 cell = floor(
        grid
    );

    vec2 local =
        fract(grid);

    float eventID;

    float strength = flashTiming(
        cell,
        eventID
    );

    if (strength < 0.004) {

        return vec3(0.0);
    }

    vec2 eventSeed =
        cell + vec2(
            eventID * 5.3,
            eventID * 11.7
        );

    // Each region has its own flash location.

    vec2 randomCenter = vec2(
        hash21(eventSeed + 12.4),
        hash21(eventSeed + 34.8)
    );

    randomCenter =
        0.28 + randomCenter * 0.44;

    vec2 sourceXZ =
        (cell + randomCenter)
        * STORM_CELL_SIZE
        - wind.xz;

    float sourceHeight = mix(
        190.0,
        270.0,
        hash21(eventSeed + 48.1)
    );

    vec3 source = vec3(
        sourceXZ.x,
        sourceHeight,
        sourceXZ.y
    );

    vec3 delta =
        position - source;

    float radius = mix(
        60.0,
        115.0,
        hash21(eventSeed + 71.9)
    );

    float d2 = dot(
        delta,
        delta
    );

    float r2 = radius * radius;

    if (d2 > r2 * 6.0) {

        return vec3(0.0);
    }

    // Feather boundaries between storm cells.

    vec2 edge = min(
        local,
        1.0 - local
    );

    float cellFade = smoothstep(
        0.0,
        0.16,
        min(edge.x, edge.y)
    );

    float visibility = lightningVisibility(
        position,
        source
    );

    float directLight = exp(
        -d2 / (r2 * 0.60)
    );

    float scattering = exp(
        -d2 / (r2 * 2.1)
    );

    vec3 white = vec3(
        0.96,
        0.98,
        1.0
    );

    vec3 blue = vec3(
        0.64,
        0.76,
        1.0
    );

    vec3 lightningColor = mix(
        white,
        blue,
        hash21(eventSeed + 83.7)
    );

    vec3 light =
        lightningColor
        * directLight
        * visibility
        * 1.65;

    light += vec3(
        0.53,
        0.65,
        0.92
    ) * scattering
      * (0.23 + visibility * 0.40);

    // Internal branching streaks.

    if (
        strength > 0.13 &&
        d2 < 6500.0
    ) {

        float bolt = boltShape(
            delta,
            hash21(eventSeed + 96.7)
        );

        light += vec3(
            0.90,
            0.95,
            1.0
        ) * bolt * 2.5;
    }

    return light
        * strength
        * cellFade;
}

// =========================================
// SILVER WHITE CLOUD LIGHTING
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

    float shadow = moonlightShadow(
        position
    );

    vec3 darkGray = vec3(
        0.105,
        0.120,
        0.155
    );

    vec3 mediumGray = vec3(
        0.285,
        0.315,
        0.365
    );

    vec3 silver = vec3(
        0.53,
        0.57,
        0.64
    );

    vec3 moonWhite = vec3(
        0.78,
        0.82,
        0.89
    );

    // Soft moonlit ambient lighting.

    vec3 color = mix(
        darkGray,
        mediumGray,
        0.42 + height * 0.50
    );

    color = mix(
        color,
        silver,
        shadow * 0.82
    );

    float highlights =
        shadow
        * (1.0 - density * 0.78);

    color = mix(
        color,
        moonWhite,
        highlights * 0.74
    );

    // Darker dense cloud interiors.

    color *= mix(
        1.12,
        0.72,
        density
    );

    // Multiple independent lightning cells.

    color += stormLightning(
        position
    );

    return clamp(
        color,
        vec3(0.025),
        vec3(1.0)
    );
}

// =========================================
// MAIN RAY MARCHING
// =========================================

void main() {

    vec3 ray = getViewDirection(
        texCoord
    );

    vec3 origin = CameraPosition;

    // Dark sky and stars behind the clouds.

    vec3 skyColor =
        midnightSky(ray)
        + renderStars(ray);

    if (
        origin.y < CLOUD_BOTTOM &&
        ray.y <= 0.001
    ) {

        fragColor = vec4(
            skyColor,
            1.0
        );

        return;
    }

    if (
        origin.y > CLOUD_TOP &&
        ray.y >= -0.001
    ) {

        fragColor = vec4(
            skyColor,
            1.0
        );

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

        fragColor = vec4(
            skyColor,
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
        startDistance
        + stepSize * 0.5;

    float transmission = 1.0;

    vec3 accumulated = vec3(0.0);

    // Volumetric cloud integration.

    for (int i = 0; i < 32; i++) {

        if (i >= steps) {

            break;
        }

        if (transmission < 0.018) {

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
                    -density * stepSize * 0.048
                );

            vec3 color = cloudLighting(
                position,
                density
            );

            // Dark atmospheric distance.

            float fog = smoothstep(
                500.0,
                2800.0,
                distanceAlongRay
            );

            vec3 distantCloud = vec3(
                0.095,
                0.115,
                0.155
            );

            color = mix(
                color,
                distantCloud,
                fog * 0.74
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

    float horizonFade =
        1.0 - smoothstep(
            2300.0,
            3000.0,
            startDistance
        );

    vec3 finalColor =
        accumulated
        + skyColor * transmission;

    finalColor = mix(
        skyColor,
        finalColor,
        horizonFade
    );

    fragColor = vec4(
        clamp(
            finalColor,
            vec3(0.0),
            vec3(1.0)
        ),
        1.0
    );
}
