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

// ==========================================
// MONOGLOW V5
// VOLUMETRIC OVERCAST STORM
// ==========================================

const float PI = 3.14159265359;

const float CLOUD_BOTTOM = 165.0;

const float CLOUD_TOP = 365.0;

const float MAX_DISTANCE = 2800.0;

const vec3 SUN_DIRECTION = vec3(
    -0.52,
    0.78,
    0.35
);

// ==========================================
// RANDOM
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

// ==========================================
// CAMERA DIRECTION
// ==========================================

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

// ==========================================
// TRUE VOLUMETRIC 3D NOISE
// ==========================================

float noise3D(vec3 p) {

    return textureLod(
        NoiseVolume,
        p / 32.0,
        0.0
    ).r;
}

// ==========================================
// WIND MOVEMENT
// ==========================================

vec3 windOffset() {

    float t = Time * CloudSpeed;

    return vec3(
        t * 0.92,
        0.0,
        t * 0.26
    );
}

// ==========================================
// MASSIVE CLOUD FORMATIONS
// ==========================================

float cloudFormation(vec3 position) {

    vec3 p = position + windOffset();

    float massive = noise3D(
        p * 0.0038
        + vec3(6.3, 11.7, 4.2)
    );

    float large = noise3D(
        p * 0.0085
        + vec3(17.2, 8.3, 12.1)
    );

    float medium = noise3D(
        p * 0.018
        + vec3(3.1, 19.5, 7.4)
    );

    return massive * 0.44
         + large * 0.35
         + medium * 0.21;
}

// ==========================================
// HEAVY OVERCAST DENSITY
// ==========================================

float cloudDensityAt(vec3 position) {

    float height = (
        position.y - CLOUD_BOTTOM
    ) / (
        CLOUD_TOP - CLOUD_BOTTOM
    );

    if (height <= 0.0 || height >= 1.0) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    float base = cloudFormation(
        position
    );

    float roughness = noise3D(
        p * 0.036
        + vec3(4.1, 7.8, 15.3)
    );

    float detail = 0.0;

    if (CloudQuality >= 1) {

        detail += (
            noise3D(
                p * 0.065
                + vec3(12.7, 4.2, 8.9)
            ) - 0.5
        ) * 0.11;
    }

    if (CloudQuality >= 2) {

        detail += (
            noise3D(
                p * 0.13
                + vec3(9.1, 18.2, 3.6)
            ) - 0.5
        ) * 0.055;
    }

    // Uneven, rounded cloud underside.

    float bottomVariation =
        (base - 0.5) * 0.25
        + (roughness - 0.5) * 0.075;

    float bottomProfile = smoothstep(
        0.0,
        0.19,
        height + bottomVariation
    );

    float topProfile = 1.0 - smoothstep(
        0.65,
        1.0,
        height
    );

    float profile =
        bottomProfile * topProfile;

    // Dense storm body.

    float threshold = mix(
        0.76,
        0.19,
        CloudDensity
    );

    float body =
        base * 0.85
        + roughness * 0.15
        + detail;

    float density = smoothstep(
        threshold - 0.12,
        threshold + 0.19,
        body
    );

    // Continuous overcast layer.
    // Prevent large blue sky openings.

    float overcast = smoothstep(
        0.50,
        0.90,
        CloudDensity
    );

    float minimumDensity =
        overcast * (
            0.27 + base * 0.24
        );

    density = max(
        density,
        minimumDensity
    );

    // Preserve variation inside thick clouds.

    density *= mix(
        0.70,
        1.15,
        roughness
    );

    return clamp(
        density * profile,
        0.0,
        1.0
    );
}

// ==========================================
// LIGHTWEIGHT SHADOW DENSITY
// ==========================================

float shadowDensity(vec3 position) {

    float height = (
        position.y - CLOUD_BOTTOM
    ) / (
        CLOUD_TOP - CLOUD_BOTTOM
    );

    if (height <= 0.0 || height >= 1.0) {

        return 0.0;
    }

    vec3 p = position + windOffset();

    float a = noise3D(
        p * 0.0038
        + vec3(6.3, 11.7, 4.2)
    );

    float b = noise3D(
        p * 0.0085
        + vec3(17.2, 8.3, 12.1)
    );

    float shape = a * 0.58 + b * 0.42;

    float profile =
        smoothstep(0.0, 0.18, height)
        * (1.0 - smoothstep(
            0.65,
            1.0,
            height
        ));

    float threshold = mix(
        0.73,
        0.20,
        CloudDensity
    );

    float density = smoothstep(
        threshold - 0.12,
        threshold + 0.23,
        shape
    );

    float floorDensity =
        smoothstep(
            0.5,
            0.9,
            CloudDensity
        ) * 0.32;

    return max(
        density,
        floorDensity
    ) * profile;
}

// ==========================================
// NATURAL CLOUD SELF SHADOWS
// ==========================================

float sunlightShadow(vec3 position) {

    vec3 direction = normalize(
        SUN_DIRECTION
    );

    float opticalDepth = shadowDensity(
        position + direction * 28.0
    ) * 1.15;

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + direction * 64.0
        ) * 0.85;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + direction * 115.0
        ) * 0.60;
    }

    return exp(
        -opticalDepth * 1.55
    );
}

// ==========================================
// STORM LIGHTNING TIMING
// ==========================================

float lightningStrength() {

    if (Lightning == 0) {

        return 0.0;
    }

    float cycle = 15.0;

    float eventID = floor(
        Time / cycle
    );

    float delay =
        2.5 + hash21(
            vec2(eventID, 57.2)
        ) * 8.0;

    float localTime =
        mod(Time, cycle) - delay;

    if (localTime < 0.0 ||
        localTime > 2.5) {

        return 0.0;
    }

    // Smooth lightning onset.

    float rise = smoothstep(
        0.0,
        0.08,
        localTime
    );

    // Bright internal lightning.

    float mainFlash = exp(
        -localTime * 4.8
    );

    // Atmospheric afterglow.

    float afterGlow = exp(
        -localTime * 1.8
    ) * 0.32;

    float strength =
        0.85 + hash21(
            vec2(eventID, 92.4)
        ) * 0.35;

    return clamp(
        rise
        * (mainFlash + afterGlow)
        * strength,
        0.0,
        1.0
    );
}

// ==========================================
// LIGHTNING SOURCE POSITION
// ==========================================

vec3 lightningPosition() {

    float eventID = floor(
        Time / 15.0
    );

    float angle = hash21(
        vec2(eventID, 91.3)
    ) * PI * 2.0;

    float distanceFromCamera =
        65.0 + hash21(
            vec2(eventID, 42.8)
        ) * 240.0;

    float lightningHeight =
        205.0 + hash21(
            vec2(eventID, 77.6)
        ) * 70.0;

    return vec3(
        CameraPosition.x
            + cos(angle)
            * distanceFromCamera,

        lightningHeight,

        CameraPosition.z
            + sin(angle)
            * distanceFromCamera
    );
}

// ==========================================
// LIGHTNING SHADOWS
// ==========================================

float lightningShadow(
    vec3 position,
    vec3 source
) {

    vec3 delta = source - position;

    float distanceToLight = length(
        delta
    );

    float opticalDepth = shadowDensity(
        position + delta * 0.33
    );

    float samples = 1.0;

    if (CloudQuality >= 1) {

        opticalDepth += shadowDensity(
            position + delta * 0.66
        );

        samples += 1.0;
    }

    if (CloudQuality >= 2) {

        opticalDepth += shadowDensity(
            position + delta * 0.16
        );

        opticalDepth += shadowDensity(
            position + delta * 0.84
        );

        samples += 2.0;
    }

    opticalDepth /= samples;

    return exp(
        -opticalDepth
        * distanceToLight
        * 0.012
    );
}

// ==========================================
// CLOUD LIGHTING
// ==========================================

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

    float shadow = sunlightShadow(
        position
    );

    // Deep storm colors.

    vec3 deepBlack = vec3(
        0.022,
        0.027,
        0.036
    );

    vec3 charcoal = vec3(
        0.095,
        0.105,
        0.125
    );

    vec3 stormGray = vec3(
        0.235,
        0.245,
        0.265
    );

    vec3 silver = vec3(
        0.52,
        0.54,
        0.57
    );

    float ambient = mix(
        0.28,
        0.90,
        height
    );

    vec3 color = mix(
        deepBlack,
        charcoal,
        ambient
    );

    color = mix(
        color,
        stormGray,
        shadow * 0.75
    );

    float highlight =
        shadow
        * (1.0 - density)
        * 0.85;

    color = mix(
        color,
        silver,
        highlight
    );

    // Dense clouds absorb more light.

    color *= mix(
        1.18,
        0.68,
        density
    );

    // ======================================
    // VOLUMETRIC LIGHTNING ILLUMINATION
    // ======================================

    if (flash > 0.002) {

        vec3 delta =
            position - flashPosition;

        float distanceSquared =
            dot(delta, delta);

        if (distanceSquared < 360000.0) {

            float directLight = exp(
                -distanceSquared / 13000.0
            );

            float scatteredLight = exp(
                -distanceSquared / 85000.0
            );

            float visibility = lightningShadow(
                position,
                flashPosition
            );

            vec3 lightningColor = vec3(
                0.77,
                0.85,
                1.0
            );

            vec3 scatteredColor = vec3(
                0.49,
                0.57,
                0.75
            );

            // Strong lightning core.

            color += lightningColor
                * directLight
                * visibility
                * flash
                * 1.35;

            // Soft illumination around
            // the lightning source.

            color += scatteredColor
                * scatteredLight
                * flash
                * (0.12 + visibility * 0.48);

            // Contrast between illuminated
            // clouds and blocked light.

            color *= 1.0 - (
                (1.0 - visibility)
                * scatteredLight
                * flash
                * 0.12
            );
        }
    }

    return clamp(
        color,
        vec3(0.012),
        vec3(1.0)
    );
}

// ==========================================
// MAIN VOLUMETRIC RENDERER
// ==========================================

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

    // Keep existing mobile presets.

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

    if (flash > 0.002) {

        flashPosition = lightningPosition();
    }

    // ======================================
    // VOLUMETRIC RAY MARCHING
    // ======================================

    for (int i = 0; i < 32; i++) {

        if (i >= steps) {

            break;
        }

        // Early termination for performance.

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

            float extinction =
                density * 0.058;

            float opacity =
                1.0 - exp(
                    -extinction * stepSize
                );

            vec3 color = cloudLighting(
                position,
                density,
                flash,
                flashPosition
            );

            // Distant storm atmosphere.

            float distanceFog = smoothstep(
                480.0,
                2500.0,
                distanceAlongRay
            );

            vec3 horizonCloud = vec3(
                0.19,
                0.205,
                0.235
            );

            color = mix(
                color,
                horizonCloud,
                distanceFog * 0.68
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

    float alpha = 1.0 - transmission;

    // Softer transition near horizon.

    float horizonFade =
        1.0 - smoothstep(
            2100.0,
            2800.0,
            startDistance
        );

    fragColor = vec4(
        accumulated * horizonFade,
        alpha * horizonFade
    );
}
