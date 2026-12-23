#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float hash21(float2 p) {
    uint2 q = uint2(int2(floor(p)) + 4096);
    uint h = q.x * 374761393u + q.y * 668265263u;
    h = (h ^ (h >> 13)) * 1274126177u;
    return float((h ^ (h >> 16)) & 0xffffffu) / 16777216.0;
}

/// Coloured-pencil paper tooth: brightness noise only, so theme hues never shift.
[[ stitchable ]] half4 paperGrain(float2 position, half4 color, float strength) {
    float n = hash21(position * 1.5) - 0.5;
    float fibre = hash21(float2(position.x * 0.45, position.y * 0.04)) - 0.5;
    half d = half((n * 0.7 + fibre * 0.3) * strength);
    return half4(clamp(color.rgb + d * color.a, 0.0h, 1.0h), color.a);
}

/// Hand-drawn "boil": nudges pixels a point or two, stepping a few times a second like a flip-book.
[[ stitchable ]] float2 crayonBoil(float2 position, float frame, float amount) {
    float2 cell = floor(position / 7.0) + frame * 17.0;
    return position + (float2(hash21(cell), hash21(cell + 91.0)) - 0.5) * amount;
}
