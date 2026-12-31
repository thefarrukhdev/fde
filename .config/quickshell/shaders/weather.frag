#version 440

// Procedural weather for the Waybar strip (used by WaybarWeather.qml):
// snow, rain with lightning, starry night, aurora and New Year fireworks. Particles live in fixed
// columns, so each pixel costs a single lookup.
// Rebuild after editing:
//   /usr/lib/qt6/bin/qsb --qt6 -o weather.frag.qsb weather.frag
//   systemctl --user restart quickshell    (Qt caches shaders by file name)

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;           // seconds
    float kind;           // 0 = snow, 1 = rain, 2 = stars, 3 = aurora, 4 = fireworks
    float lightningOn;    // 1 = rain comes with lightning
    float meteorPeriod;   // seconds between shooting stars
    float meteorSeconds;  // how long one stays visible
    vec2 resolution;      // item size, px
};

const float FLAKE_COLUMN = 24.0;    // lower = denser snow
const float DROP_COLUMN = 18.0;     // lower = heavier rain
const float STAR_COLUMN = 22.0;     // lower = more stars
const float SLANT = 0.2126;         // tan(12 degrees)
const vec3 RAIN_COLOR = vec3(0.725, 0.839, 0.949);

// Lightning is kept rare and faint so the bar stays readable and easy on the
// eyes: one strike plus a weaker echo per period.
const float FLASH_PERIOD = 11.0;
const float FLASH_REACH = 420.0;    // px lit on each side of the bolt

// Dave Hoskins' hash: four independent values in [0, 1) per seed.
vec4 hash(vec2 seed) {
    vec4 p = fract(seed.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
    p += dot(p, p.wzxy + 33.33);
    return fract((p.xxyz + p.yzzw) * p.zywx);
}

vec4 snow(vec2 p) {
    float column = floor(p.x / FLAKE_COLUMN);
    vec4 c = hash(vec2(column, 1.0));

    float period = resolution.y + 4.0;
    float travel = c.x * period + (6.0 + c.y * 12.0) * time;
    vec4 f = hash(vec2(column, floor(travel / period) + 7.0));    // new flake per fall

    float radius = 0.75 + f.x * 1.25;
    float sway = 1.0 + f.y * 3.0;
    vec2 centre = vec2(
        (column + 0.5) * FLAKE_COLUMN + (f.z - 0.5) * 12.0 + sin(time * 1.6 + c.z * 6.2832) * sway,
        mod(travel, period) - 2.0);

    float alpha = (0.45 + f.w * 0.5) * (1.0 - smoothstep(radius - 0.5, radius + 0.5, distance(p, centre)));
    return vec4(vec3(alpha), alpha);
}

vec4 rainfall(vec2 p) {
    // Shear so that every slanted streak becomes a vertical line in u.
    float u = p.x + p.y * SLANT;
    float column = floor(u / DROP_COLUMN);
    vec4 c = hash(vec2(column, 3.0));

    float speed = 90.0 + c.y * 60.0;
    // 30 px of slack lets a drop finish its splash before it respawns.
    float period = resolution.y * (1.0 + c.z) + 30.0;
    float travel = c.x * period + speed * time;
    vec4 d = hash(vec2(column, floor(travel / period) + 11.0));

    float head = mod(travel, period);               // lower end of the streak
    float dx = u - ((column + 0.5) * DROP_COLUMN + (d.x - 0.5) * 9.0);
    float len = 6.0 + d.y * 6.0;

    float streak = clamp(1.0 - abs(dx), 0.0, 1.0)
                 * clamp(head - p.y, 0.0, 1.0)
                 * clamp(p.y - (head - len), 0.0, 1.0)
                 * (0.4 + d.z * 0.45);

    // A short flat splash for 1/6 s after the drop reaches the bottom.
    float fade = 1.0 - (head - resolution.y) / speed * 6.0;
    float splash = 0.0;
    if (head >= resolution.y && fade > 0.0) {
        float halfWidth = 1.0 + (1.0 - fade) * 3.0;
        splash = fade * 0.8
               * clamp(1.0 - abs(p.y - (resolution.y - 1.5)), 0.0, 1.0)
               * (1.0 - smoothstep(halfWidth - 0.5, halfWidth + 0.5, abs(dx)));
    }

    float alpha = max(streak, splash);
    return vec4(RAIN_COLOR * alpha, alpha);
}

vec4 starfield(vec2 p) {
    float column = floor(p.x / STAR_COLUMN);
    vec4 c = hash(vec2(column, 5.0));
    vec4 d = hash(vec2(column, 6.0));

    vec2 centre = vec2((column + 0.15 + c.x * 0.7) * STAR_COLUMN,
                       3.0 + c.y * (resolution.y - 6.0));
    vec2 off = p - centre;
    float twinkle = 0.5 + 0.5 * sin(time * (0.6 + c.z * 1.8) + c.w * 6.2832);
    float core = 1.0 - smoothstep(0.4, 1.2 + d.x * 0.7, length(off));

    // About one star in eight is bright enough to show four short rays.
    float rays = 0.0;
    if (d.y > 0.87) {
        vec2 a = abs(off);
        rays = (clamp(1.0 - a.x, 0.0, 1.0) * clamp(1.0 - a.y / 4.0, 0.0, 1.0)
              + clamp(1.0 - a.y, 0.0, 1.0) * clamp(1.0 - a.x / 4.0, 0.0, 1.0)) * twinkle;
    }

    float alpha = min((core + rays * 0.7) * (0.35 + 0.65 * twinkle), 1.0);
    vec3 color = mix(vec3(0.75, 0.83, 1.0), vec3(1.0, 0.91, 0.75), step(0.75, d.z));
    return vec4(color * alpha, alpha);
}

vec4 meteor(vec2 p) {
    float phase = mod(time, meteorPeriod);
    if (phase >= meteorSeconds)
        return vec4(0.0);
    float progress = phase / meteorSeconds;
    vec4 c = hash(vec2(floor(time / meteorPeriod), 13.0));

    vec2 start = vec2((0.05 + c.x * 0.75) * resolution.x, 2.0 + c.y * 6.0);
    vec2 path = vec2(280.0, resolution.y - 14.0);
    vec2 dir = normalize(path);
    vec2 head = start + path * progress;

    const float TRAIL = 70.0;
    float back = clamp(dot(head - p, dir), 0.0, TRAIL);    // distance behind the head
    float body = 1.0 - smoothstep(0.3, 1.4, distance(p, head - dir * back));
    float alpha = body * (1.0 - back / TRAIL) * sin(progress * 3.14159);
    return vec4(vec3(alpha), alpha);
}

vec4 lightning(vec2 p) {
    float cycle = floor(time / FLASH_PERIOD);
    vec4 c = hash(vec2(cycle, 17.0));
    // The strike lands at a random moment of each period.
    float t = mod(time, FLASH_PERIOD) - 1.0 - c.x * (FLASH_PERIOD - 3.0);
    if (t < 0.0 || t > 0.8)
        return vec4(0.0);

    float power = exp(-t * 12.0) + (t > 0.2 ? 0.6 * exp(-(t - 0.2) * 8.0) : 0.0);
    float x0 = (0.08 + c.y * 0.84) * resolution.x;
    float glow = power * 0.3 * (1.0 - smoothstep(0.0, FLASH_REACH, abs(p.x - x0)));

    // Jagged bolt: straight segments between random offsets every 6 px down.
    float segment = floor(p.y / 6.0);
    float a = hash(vec2(segment, cycle + 23.0)).x;
    float b = hash(vec2(segment + 1.0, cycle + 23.0)).x;
    float x = x0 + (mix(a, b, fract(p.y / 6.0)) - 0.5) * 22.0;
    float bolt = power * (1.0 - smoothstep(0.4, 1.6, abs(p.x - x)));

    float alpha = min(max(glow, bolt), 1.0);
    return vec4(vec3(0.82, 0.87, 1.0) * alpha, alpha);
}

// One aurora curtain: a bright lower edge that fades upwards, travelling in
// patches and striped with fine vertical rays.
vec4 curtain(vec2 p, float seed, float base, float speed) {
    float t = time * speed;
    float edge = resolution.y * base
               + 5.0 * sin(p.x * 0.0071 + t + seed)
               + 3.0 * sin(p.x * 0.0173 - t * 1.7 + seed * 2.3);
    float above = edge - p.y;
    float shape = above > 0.0 ? exp(-above / 15.0) : exp(above / 3.5);
    float lit = smoothstep(-0.7, 0.9, sin(p.x * 0.0049 - t * 0.8 + seed * 5.0)
                                    + 0.6 * sin(p.x * 0.0127 + t * 1.3 + seed));
    float rays = 0.72 + 0.28 * sin(p.x * 0.19 + 2.5 * sin(p.x * 0.031 + t * 2.0 + seed));

    // Green at the edge, violet higher up and along some stretches.
    float violet = 0.05 + 0.3 * sin(p.x * 0.0031 + t * 0.6 + seed * 3.0) + max(above - 4.0, 0.0) / 22.0;
    vec3 color = mix(vec3(0.22, 0.95, 0.62), vec3(0.62, 0.40, 1.0), clamp(violet, 0.0, 1.0));

    float alpha = shape * lit * rays * 0.5;    // capped so the bar stays readable
    return vec4(color * alpha, alpha);
}

vec4 aurora(vec2 p) {
    vec4 front = curtain(p, 0.0, 0.80, 0.35);
    vec4 behind = curtain(p, 2.1, 0.52, 0.22) * 0.75;
    return front + behind * (1.0 - front.a);
}

// Fireworks: one launcher per column, each on its own clock. A shell bursts into
// SPARKS points that spread with an ease-out, sag a little and fade.
const float BURST_COLUMN = 110.0;   // lower = more fireworks
const float BURST_PERIOD = 1.5;     // s
const float SPARKS = 16.0;
const float TAU = 6.2831853;

vec4 burst(vec2 p, float column) {
    float phase = time / BURST_PERIOD + hash(vec2(column, 5.0)).x;
    float age = fract(phase);                        // 0 = bang, 1 = gone
    vec4 r = hash(vec2(column, floor(phase)));
    vec2 centre = vec2((column + 0.2 + 0.6 * r.x) * BURST_COLUMN,
                       resolution.y * (0.3 + 0.35 * r.y));
    float spread = (16.0 + 26.0 * r.z) * (1.0 - pow(1.0 - age, 3.0));
    vec2 d = p - centre - vec2(0.0, 7.0 * age * age);
    float step = TAU / SPARKS;
    float angle = floor(atan(d.y, d.x) / step + 0.5) * step;
    vec2 ray = vec2(cos(angle), sin(angle));
    float glow = smoothstep(2.3, 0.4, length(d - ray * spread));
    float trail = smoothstep(1.4, 0.2, length(d - ray * spread * 0.72)) * 0.55;
    float flash = smoothstep(9.0, 0.0, length(d)) * max(0.0, 1.0 - age * 6.0);
    float alpha = clamp((glow + trail) * (1.0 - age * age) + flash * 0.7, 0.0, 1.0);
    vec3 tint = 0.62 + 0.38 * cos(TAU * (r.w + vec3(0.0, 0.33, 0.67)));
    return vec4(tint * alpha, alpha);
}

vec4 fireworks(vec2 p) {
    float column = floor(p.x / BURST_COLUMN);
    vec4 color = burst(p, column);
    color += burst(p, column - 1.0) * (1.0 - color.a);
    color += burst(p, column + 1.0) * (1.0 - color.a);
    return color;
}

void main() {
    vec2 p = qt_TexCoord0 * resolution;
    vec4 color;
    if (kind < 0.5) {
        color = snow(p);
    } else if (kind < 1.5) {
        color = rainfall(p);
        if (lightningOn > 0.5)
            color += lightning(p) * (1.0 - color.a);
    } else if (kind < 2.5) {
        vec4 shooting = meteor(p);
        color = shooting + starfield(p) * (1.0 - shooting.a);
    } else if (kind < 3.5) {
        color = aurora(p);
    } else {
        color = fireworks(p);
    }
    fragColor = color * qt_Opacity;
}
