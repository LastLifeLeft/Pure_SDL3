// Foreground pattern: rotating radial rays from the screen center.
// Only fragments inside the stencil mask reach this shader's output.

cbuffer FragUniforms : register(b0, space3) {
    float time;
    float pad0, pad1, pad2;
};

struct PSInput {
    float4 position : SV_POSITION;
    float2 uv       : COLOR0;
};

float4 main(PSInput input) : SV_TARGET {
    float2 p     = input.uv - 0.5;
    float angle  = atan2(p.y, p.x);
    float ray    = sin(angle * 6.0 + time * 3.0) * 0.5 + 0.5;
    float radial = saturate(1.0 - length(p) * 1.3);
    float3 c     = lerp(float3(1.0, 0.85, 0.20), float3(1.0, 0.30, 0.10), ray);
    return float4(c * (0.3 + 0.7 * radial), 1.0);
}
