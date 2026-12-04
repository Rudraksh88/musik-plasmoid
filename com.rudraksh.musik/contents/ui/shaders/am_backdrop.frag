#version 440

// Apple Music style full-art backdrop (AmBackdrop.qml).
//
// Draws the colour field the album art fades into, plus the fade itself:
//   - flat: one colour (the art's bottom-band colour), deepening toward the bottom
//   - dynamic: six soft colour blobs sampled from the art, drifting slowly and
//     blended like metaballs, so the field never reads as a linear gradient
//   - wave: a liquid level inside the fade rises and falls with the music spectrum
//
// Output is premultiplied. Rebuild the .qsb after editing:
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o am_backdrop.frag.qsb am_backdrop.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // item size, px
    float fadeStart;    // px: colour starts here (before the wave lifts it)
    float fadeEnd;      // px: colour fully opaque here
    float time;         // seconds, drives the blob drift
    float dynamic;      // 0 flat colour, 1 blobs
    float waveAmp;      // px the fade edge may rise at full level
    float waveTime;     // seconds, drives the idle ripple
    float deepen;       // brightness multiplier reached at the bottom edge
    vec4 base;          // flat colour
    vec4 c0;            // upper blobs: art bottom band, left / centre / right
    vec4 c1;
    vec4 c2;
    vec4 c3;            // lower blobs: art middle band, left / centre / right
    vec4 c4;
    vec4 c5;
    vec4 s0;            // 16 spectrum levels, 0..1, low to high frequency
    vec4 s1;
    vec4 s2;
    vec4 s3;
};

float easeSine(float t) {
    t = clamp(t, 0.0, 1.0);
    return 0.5 - 0.5 * cos(3.14159265 * t);
}

float level(int i) {
    i = clamp(i, 0, 15);
    vec4 v = i < 4 ? s0 : (i < 8 ? s1 : (i < 12 ? s2 : s3));
    int k = i - (i / 4) * 4;
    return k == 0 ? v.x : (k == 1 ? v.y : (k == 2 ? v.z : v.w));
}

// Smooth curve through the 16 spectrum levels across the width.
float spectrumAt(float x) {
    float f = clamp(x, 0.0, 1.0) * 15.0;
    int i = int(floor(f));
    float t = f - float(i);
    float a = level(i - 1);
    float b = level(i);
    float c = level(i + 1);
    float d = level(i + 2);
    // Catmull-Rom
    float t2 = t * t;
    float t3 = t2 * t;
    float v = 0.5 * ((2.0 * b) + (-a + c) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t2
                     + (-a + 3.0 * b - 3.0 * c + d) * t3);
    return clamp(v, 0.0, 1.0);
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 blobField(vec2 p) {
    float w = size.x;
    // Upper row sits just under the art, lower row deeper in the popup.
    float yUpper = fadeEnd * 0.92;
    float yLower = fadeEnd + (size.y - fadeEnd) * 0.6;
    float r = w * 0.55;
    float drift = w * 0.14;

    vec2 centres[6];
    centres[0] = vec2(w * 0.16, yUpper) + drift * vec2(sin(time * 0.31 + 0.0), cos(time * 0.23 + 1.3));
    centres[1] = vec2(w * 0.50, yUpper) + drift * vec2(sin(time * 0.27 + 2.1), cos(time * 0.35 + 0.4));
    centres[2] = vec2(w * 0.84, yUpper) + drift * vec2(sin(time * 0.22 + 4.2), cos(time * 0.29 + 2.7));
    centres[3] = vec2(w * 0.22, yLower) + drift * vec2(sin(time * 0.19 + 1.1), cos(time * 0.26 + 3.9));
    centres[4] = vec2(w * 0.55, yLower) + drift * vec2(sin(time * 0.33 + 5.0), cos(time * 0.21 + 0.9));
    centres[5] = vec2(w * 0.86, yLower) + drift * vec2(sin(time * 0.25 + 3.3), cos(time * 0.31 + 5.6));

    vec3 colours[6];
    colours[0] = c0.rgb;
    colours[1] = c1.rgb;
    colours[2] = c2.rgb;
    colours[3] = c3.rgb;
    colours[4] = c4.rgb;
    colours[5] = c5.rgb;

    // The flat colour keeps a small share everywhere, so gaps between blobs
    // fall back to it instead of to whichever blob happens to be nearest.
    vec3 sum = base.rgb * 0.12;
    float total = 0.12;
    for (int i = 0; i < 6; ++i) {
        vec2 d = (p - centres[i]) / r;
        float wgt = exp(-2.2 * dot(d, d));
        sum += colours[i] * wgt;
        total += wgt;
    }
    return sum / total;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float x = qt_TexCoord0.x;

    // Base fade: long and eased, so the art melts into the colour.
    float alpha = easeSine((p.y - fadeStart) / max(1.0, fadeEnd - fadeStart));

    // Music wave: a liquid level inside the fade whose soft edge follows the
    // spectrum (a smooth curve through the 16 bands, low to high left to
    // right) plus a travelling ripple. Its strength scales with loudness, so
    // silence leaves exactly the plain fade.
    if (waveAmp > 0.0) {
        float avg = 0.0;
        for (int i = 0; i < 16; ++i)
            avg += level(i);
        avg /= 16.0;
        float ripple = 0.5 + 0.5 * sin(x * 6.2831853 * 1.3 - waveTime * 1.7);
        float lift = waveAmp * (0.8 * spectrumAt(x) + 0.2 * ripple * min(1.0, avg * 2.0));
        float line = fadeStart + (fadeEnd - fadeStart) * 0.5 - lift;
        float edge = size.x * 0.09;
        float strength = 0.6 * clamp(avg * 2.5, 0.0, 1.0);
        float liquid = strength * easeSine((p.y - (line - edge)) / (2.0 * edge));
        alpha = alpha + (1.0 - alpha) * liquid;
    }

    vec3 colour = mix(base.rgb, blobField(p), dynamic);

    // Deepen gently below the fade (eased, so it adds no line of its own).
    float below = easeSine((p.y - fadeEnd) / max(1.0, size.y - fadeEnd));
    colour *= mix(1.0, deepen, below);

    // Dither against banding in the long, low-contrast gradients.
    colour += (hash(p) - 0.5) / 255.0;

    fragColor = vec4(colour * alpha, alpha) * qt_Opacity;
}
