#version 440

// The Apple Music style's surface edge: macdialog's bellrim.frag (the light,
// unchanged; keep in step with qml/shaders/bellrim.frag) plus the dark outline
// that macdialog's Plate.qml strokes with a Shape. Shape strokes don't render
// in plasmashell, and solving both on the same cubic corner keeps the line
// and the light concentric.
//
// The outline: a band `outlineWidth` deep from the item's edge, its strength
// eased across the width as Plate.qml's stroke gradient (full at the sides,
// outlineCenter of it from `outlineSideStop` to 1 - outlineSideStop). Light
// starts at its inner edge (innerEdge). Output is premultiplied: the light is
// added (alpha 0, plus-lighter), the outline composites over.
//
// Rebuild after editing:
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o am_glassedge.frag.qsb am_glassedge.frag
//
// The surfboard dock's glass edge on the card, after Rex's glass: the top and
// bottom light swells to the middle of the edge in a cosine bell (bellEnds
// where the corners begin to bellPeak mid-edge; the dock's 0.70 to 1 read
// flat here, so this file departs from bellrim.frag there, and in evening the
// light out round the corners), a rim runs down the sides
// fading out at mid-height, and a glow under
// the rim falls off exponentially. It evaluates per fragment what the dock's
// Grid painter (svelte-dock stacks/native/tooltippaint.cpp, paintBellLight)
// paints, with the helpers of its header pill shader (glassblob.frag). The
// dock's own dialog (svelte-dock dialog/qml/shaders/bellrim.frag) is this
// file; keep the two in step:
//  - the light's contour bands, each a stroke of width step + 0.5 at insets
//    innerEdge + i step, added rather than composited over each other: the
//    rim over each device pixel's footprint, the glow on 1x rows read
//    bilinearly;
//  - the top/bottom fades over the card's height, the bell across its width
//    and the side rim, |2t - 1| down the height;
//  - the light kept inside the outline's inner edge, and the sum dithered, so
//    a faint glow has no contour bands.
// The painter's contours keep the corner radius and move the corner inwards
// (its path at inset i is the card's outline for a box shrunk by i), so the
// depth of a point is solved on the card's own cubic corner rather than taken
// from a distance function.
//
// The light goes out with zero alpha, which turns Qt Quick's premultiplied
// src-over into plus-lighter (as additive.frag does for the 1 px rim it
// replaces); `additive` 0 draws it as white src-over instead.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float cornerRadius;
    float handleFactor; // the cubic corner's handle, as a fraction of the radius
    float innerEdge;    // the outline's inner edge: the light starts here
    float rimDepth;
    float rimLight;
    float glowDepth;
    float glowLight;
    float additive;
    vec4 outlineColor;      // premultiplied
    float outlineWidth;
    float outlineCenter;    // centre strength as a fraction of the sides'
    float outlineSideStop;  // where the side strength has eased to the centre's
    float bellEnds;         // the bell's level where the corners begin
    float bellPeak;         // and at mid-edge
    float vibrancy;         // 0: white light, 1: the hue of what is beneath
    float tintSaturation;   // saturation boost of that hue
};
// A small, mipmapped copy of the content under the edge (same rect).
layout(binding = 1) uniform sampler2D tintSource;

// The bell's level at the sides in the dock's painter: the side rim keeps
// it, so a deeper bell (bellEnds) dims only the top and bottom light.
const float kSideBell = 0.70;
const float kSideRim = 0.35;
const float kGlowFalloff = 2.5;

// The top-left corner about its centre, radius 1: from the side's end (-1, 0)
// to the top's (0, -1), handles along both edges.
vec2 corner(float t) {
    float u = 1.0 - t;
    float b = 3.0 * u * u * t;
    float c = 3.0 * u * t * t;
    return vec2(-(u * u * u) - b - c * handleFactor, -b * handleFactor - c - t * t * t);
}

// How far in the contour through p lies. q is p measured from the nearest
// side and the nearest of top and bottom. The contour at inset i has its
// corner centre at (i + r, i + r), so a corner point is that centre plus
// r corner(t): q.x - q.y fixes t (corner.x - corner.y rises from -1 to 1),
// and i follows. Beyond the corner the contour is a straight edge.
float depthAt(vec2 p) {
    vec2 q = min(p, itemSize - p);
    float r = clamp(cornerRadius, 0.0, 0.5 * min(itemSize.x, itemSize.y));
    float diff = q.x - q.y;
    if (r <= 0.0 || abs(diff) >= r) return min(q.x, q.y);
    float target = diff / r;
    float lo = 0.0;
    float hi = 1.0;
    for (int i = 0; i < 18; ++i) {
        float mid = 0.5 * (lo + hi);
        vec2 b = corner(mid);
        if (b.x - b.y < target) lo = mid; else hi = mid;
    }
    return q.x - r - r * corner(0.5 * (lo + hi)).x;
}

// Straight-edge pixel coverage of distance < 0, as in the dock's glassblob.frag.
float coverage(float distance) {
    vec2 slope = abs(vec2(dFdx(distance), dFdy(distance)));
    float major = max(max(slope.x, slope.y), 0.00001);
    float minor = min(slope.x, slope.y);
    float x = abs(distance);
    float tail;
    if (x >= 0.5 * (major + minor)) {
        tail = 0.0;
    } else if (x <= 0.5 * (major - minor)) {
        tail = 0.5 - x / major;
    } else {
        float edge = 0.5 * (major + minor) - x;
        tail = edge * edge / (2.0 * major * max(minor, 0.00001));
    }
    return distance < 0.0 ? 1.0 - tail : tail;
}

// Across the straight part of the edge only, so the fade lands on bellEnds
// right where the corner begins rather than flattening out before it.
float bell(float x) {
    float r = clamp(cornerRadius, 0.0, 0.5 * itemSize.x);
    float t = clamp((x - r) / max(itemSize.x - 2.0 * r, 1.0), 0.0, 1.0);
    return (bellPeak + bellEnds) * 0.5 + (bellPeak - bellEnds) * 0.5 * cos(6.28318530718 * (t - 0.5));
}

float glowFalloff(float u) {
    float end = exp(-kGlowFalloff);
    return (exp(-kGlowFalloff * u) - end) / (1.0 - end);
}

// The bands' added light over depths lo .. hi, per unit of depth: each band a
// stroke of width step + 0.5 on its contour, at its shape's value.
float bandsAdded(float lo, float hi, float depth, bool exponential) {
    if (depth <= 0.0) return 0.0;
    float steps = max(ceil(depth), 1.0);
    float step = depth / steps;
    float halfWidth = (step + 0.5) * 0.5;
    float sum = 0.0;
    for (int i = 0; i < 64; ++i) {
        if (float(i) >= steps) break;
        float centre = innerEdge + float(i) * step;
        float u = float(i) / steps;
        float shape = exponential ? glowFalloff(u) : 1.0 - u;
        sum += shape * clamp(min(hi, centre + halfWidth) - max(lo, centre - halfWidth), 0.0, hi - lo);
    }
    return sum / (hi - lo);
}

// The glow at `depth`: its 1x rows, bilinearly.
float bellGlow(float depth) {
    if (glowLight <= 0.0) return 0.0;
    float f = depth - 0.5;
    float row = floor(f);
    float a = row < 0.0 ? 0.0 : bandsAdded(row, row + 1.0, glowDepth, true);
    float b = row + 1.0 < 0.0 ? 0.0 : bandsAdded(row + 1.0, row + 2.0, glowDepth, true);
    return glowLight * mix(a, b, f - row);
}

// The rim over this device pixel's footprint (`unit` logical px deep).
float bellRimLight(float depth, float unit) {
    if (rimLight <= 0.0) return 0.0;
    return rimLight * bandsAdded(depth - 0.5 * unit, depth + 0.5 * unit, rimDepth, false);
}

// The painter's vertical mask: 1 at the top, 0 from `fade` to 1 - fade of the
// height, 1 again at the bottom.
float verticalMask(float y, float height, float bandDepth) {
    float fade = clamp((innerEdge + cornerRadius * 0.5 + bandDepth) / height, 0.0, 0.5);
    if (fade <= 0.0) return 0.0;
    float t = y / height;
    return clamp(max(1.0 - t / fade, (t - (1.0 - fade)) / fade), 0.0, 1.0);
}

// Triangular dither in (-1, 1) code values, fixed per screen pixel. Floats
// only (Dave Hoskins' hash12): the shader also bakes for GLSL without uints.
float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float dither(vec2 pixel) {
    return hash12(pixel) + hash12(pixel + vec2(17.0, 59.0)) - 1.0;
}

// The light's colour: the hue under this point at full brightness, so the
// light picks up what it sits on instead of washing it toward white. Near
// black has no hue to speak of, and stays white.
vec3 lightColour(vec4 under) {
    if (vibrancy <= 0.0 || under.a < 0.001) return vec3(1.0);
    vec3 c = under.rgb / under.a;
    float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
    c = max(mix(vec3(luma), c, tintSaturation), 0.0);
    float top = max(max(c.r, c.g), c.b);
    if (top <= 0.0) return vec3(1.0);
    float weight = vibrancy * smoothstep(0.02, 0.12, top);
    vec3 hue = c / top;
    // A saturated hue adds far less light than white; give back half of the
    // difference so the tinted rim reads as strong, only coloured.
    float hueLuma = dot(hue, vec3(0.2126, 0.7152, 0.0722));
    hue *= mix(1.0, 1.0 / max(hueLuma, 0.3), 0.5);
    return mix(vec3(1.0), hue, weight);
}

void main() {
    vec2 p = qt_TexCoord0 * itemSize;
    // Sampled first, in uniform control flow (implicit LOD), and biased up
    // the mip chain so the hue is an average, not the art's fine detail.
    vec4 under = texture(tintSource, qt_TexCoord0, 2.5);
    float depth = depthAt(p);
    // Derivatives first, while every fragment of the quad is still running.
    float inside = coverage(innerEdge - depth);
    float unit = length(vec2(dFdx(p.x), dFdy(p.x)));
    // How tightly the contours pack, 1 on the straight edges. They keep the
    // corner radius and only move inwards, so round a corner they spread
    // (about 1/sqrt(2) apart at 45 degrees) and the light there runs thicker;
    // scaling by this keeps its total across the edge the same all round.
    float packing = clamp(length(vec2(dFdx(depth), dFdy(depth))) / max(unit, 0.0001), 0.0, 1.0);
    float height = max(itemSize.y, 1.0);
    float lit = 0.0;
    if (inside > 0.0 && depth < innerEdge + max(rimDepth, glowDepth) + 2.0) {
        float t = clamp(p.y / height, 0.0, 1.0);
        float across = bell(p.x);
        float rimRow = max(verticalMask(p.y, height, rimDepth) * across,
                           kSideRim * abs(2.0 * t - 1.0) * kSideBell);
        lit = (bellGlow(depth) * verticalMask(p.y, height, glowDepth) * across
               + bellRimLight(depth, unit) * rimRow) * packing * inside * qt_Opacity;
    }
    vec3 v = vec3(0.0);
    if (lit > 0.0)
        v = max(floor(lit * lightColour(under) * 255.0 + dither(gl_FragCoord.xy) + 0.5), 0.0) / 255.0;

    // Outline band: covered between depth 0 and outlineWidth.
    float band = clamp(coverage(depth - outlineWidth) - coverage(depth), 0.0, 1.0);
    float x = clamp(p.x / max(itemSize.x, 1.0), 0.0, 1.0);
    float side = min(x, 1.0 - x);
    float strength = mix(1.0, outlineCenter, clamp(side / max(outlineSideStop, 0.0001), 0.0, 1.0));
    vec4 line = outlineColor * (band * strength * qt_Opacity);

    // Light added on top of the outline (both inside this one fragment).
    fragColor = vec4(line.rgb + v, line.a + (additive > 0.5 ? 0.0 : max(max(v.r, v.g), v.b)));
}
