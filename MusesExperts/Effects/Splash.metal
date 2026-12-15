#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The splash: a night sky with a slow aurora, and the glass ball over it.

static float hash21(float2 p) {
    p = fract(p * float2(127.1, 311.7));
    p += dot(p, p + 34.53);
    return fract(p.x * p.y);
}
static float noise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3 - 2 * f);
    return mix(mix(hash21(i), hash21(i + float2(1, 0)), f.x),
               mix(hash21(i + float2(0, 1)), hash21(i + float2(1, 1)), f.x), f.y);
}
static float silk(float2 p) { return noise(p) * 0.6 + noise(p * 2.1 + 7.3) * 0.28 + noise(p * 4.3 + 1.9) * 0.12; }

/// `lift` follows the ball up: the aurora climbs after it. `on` fades in from the black launch screen.
[[ stitchable ]] half4 splashSky(float2 pos, half4 color, float2 size, float t, float lift, float on) {
    float2 uv = pos / size;
    float3 top = float3(0.035, 0.027, 0.055), mid = float3(0.11, 0.06, 0.22), low = float3(0.36, 0.20, 0.78);
    float y = uv.y + lift * 0.22;
    float3 c = mix(top, mid, smoothstep(0.1, 0.62, y));
    c = mix(c, low, smoothstep(0.55, 1.12, y) * 0.9);

    // Two folded sheets of light that drift across the lower half.
    float2 q = float2(uv.x * 1.5, y * 2.2);
    float w = silk(q + float2(t * 0.10, -t * 0.07));
    float a = silk(q * float2(0.9, 1.4) + w * 1.9 + float2(-t * 0.06, t * 0.05));
    float b = silk(q * float2(1.3, 0.8) - w * 1.5 + float2(t * 0.08, t * 0.03) + 4.0);
    float zone = smoothstep(0.38, 0.98, y);
    c += float3(1.00, 0.42, 0.72) * smoothstep(0.48, 0.82, a) * zone * 0.75;   // Lumi
    c += float3(0.77, 0.66, 1.00) * smoothstep(0.50, 0.85, b) * zone * 0.60;   // Ava
    c += float3(1.00, 0.69, 0.54) * smoothstep(0.62, 0.95, a * b * 1.9) * zone * 0.55; // June

    // Stars, only where it is dark.
    float2 g = pos / 46, id = floor(g);
    float h = hash21(id);
    float2 star = float2(hash21(id + 3.1), hash21(id + 8.7)) * 0.7 + 0.15;
    float tw = 0.55 + 0.45 * sin(t * (0.8 + h * 2.2) + h * 40);
    c += step(0.62, h) * smoothstep(0.045, 0.0, length(fract(g) - star)) * tw * (1 - zone) * 0.7;

    c += (hash21(pos + fract(t)) - 0.5) / 160;   // dither: no banding on the dark part
    return half4(half3(saturate(c) * on), 1) * color.a;
}

/// The glass ball. `glass` 1 = solid, 0 = gone; `ring` is the radius (pt) of the
/// shock ring the pop sends out and `kick` its strength.
[[ stitchable ]] half4 splashGlass(float2 p, SwiftUI::Layer layer, float2 size, float2 c, float R, float2 slosh,
                                   float glass, float t, float ring, float kick) {
    float2 v = p - c;
    float len = length(v);
    float2 n = v / max(len, 1e-3);
    float r = len / R;

    // The pop pushes the picture outwards in a travelling ring.
    float band = kick > 0 ? exp(-pow((len - ring) / 34, 2.0)) * kick : 0;
    float2 lo = float2(0.5), hi = size - 0.5;   // never read past the screen
    float2 at = clamp(p - n * band * 26, lo, hi);

    if (glass <= 0.001 || r > 1.4) {
        half4 s = layer.sample(at);
        return s + half4(half3(0.9, 0.8, 1.0) * half(band * 0.22), half(band * 0.10)) * s.a;
    }

    float aa = 1.2 / R;
    float inside = 1 - smoothstep(1 - aa, 1 + aa, r);

    // Refraction: gentle magnification in the middle, a strong pull at the rim,
    // each colour bent a little differently.
    float bev = smoothstep(0.70, 1.0, r);
    float k = (0.04 + 0.30 * bev * bev) * glass;
    float2 bend = v * k + slosh * (1 - r * r) * glass;
    float disp = 0.10 * bev;
    half4 base = layer.sample(at);
    half4 lens = half4(layer.sample(clamp(at - bend * (1 + disp), lo, hi)).r, layer.sample(clamp(at - bend, lo, hi)).g,
                       layer.sample(clamp(at - bend * (1 - disp), lo, hi)).b, base.a);
    half3 col = mix(base.rgb, lens.rgb, half(inside));

    // Light on the glass.
    float ang = atan2(n.y, n.x);
    float3 iris = 0.62 + 0.38 * cos(6.2832 * (ang * 0.32 + r * 1.3 + t * 0.05 + float3(0.02, 0.36, 0.68)));
    iris = mix(iris, float3(0.86, 0.78, 1.0), 0.45);
    float up = saturate(dot(n, normalize(float2(-0.35, -0.94))));
    float down = saturate(dot(n, normalize(float2(0.45, 0.89))));
    float fres = pow(saturate(r), 8.0);
    float edge = min(0.035, 5.0 / R);           // a hairline at any size
    float rim = smoothstep(1 - edge, 1 - edge * 0.35, r) * (1 - smoothstep(1 - edge * 0.3, 1.0 + aa, r));
    float sheen = smoothstep(0.74, 0.92, r) * (1 - smoothstep(0.93, 0.975, r));
    // A soft window reflected near the top left.
    float2 w = (v / R - float2(-0.40, -0.60)) * float2x2(0.82, -0.57, 0.57, 0.82);
    float window = exp(-(w.x * w.x / 0.040 + w.y * w.y / 0.006));
    float3 light = iris * (fres * (0.16 + 0.30 * up + 0.30 * down))
                 + float3(1.0) * rim * (0.30 + 0.60 * up + 0.35 * down)
                 + float3(1.0, 0.97, 1.0) * (sheen * pow(up, 2.5) * 0.34 + window * 0.42)
                 + float3(0.80, 0.70, 1.0) * 0.035;
    light *= inside * glass;

    // A halo just outside, so the ball glows against the dark.
    float halo = (1 - inside) * pow(saturate(1 - (r - 1) / 0.4), 3.0) * (0.10 + 0.10 * up) * glass;
    light += float3(0.62, 0.45, 1.0) * halo;

    half3 l = half3(saturate(light));
    half alpha = max(base.a, max(l.r, max(l.g, l.b)));
    return half4(min(col + l * (1 - col * 0.55), half3(alpha)), alpha);
}
