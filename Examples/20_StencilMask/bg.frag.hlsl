// Background pattern: diagonal moving stripes in cyan/magenta.
// SDL_gpu D3D12: fragment uniforms live in b0/space3.

cbuffer FragUniforms : register(b0, space3) {
    float time;
    float pad0, pad1, pad2;
};

struct PSInput {
    float4 position : SV_POSITION;
    float2 uv       : COLOR0;
};

float4 main(PSInput input) : SV_TARGET {
    float wave = sin((input.uv.x + input.uv.y) * 10.0 + time * 2.0) * 0.5 + 0.5;
    float3 c   = lerp(float3(0.08, 0.18, 0.35), float3(0.55, 0.18, 0.55), wave);
    return float4(c, 1.0);
}
