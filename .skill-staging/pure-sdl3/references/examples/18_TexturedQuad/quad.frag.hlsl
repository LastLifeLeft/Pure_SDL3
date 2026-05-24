// Fragment shader: sample the bound texture with the interpolated UV.
// SDL_gpu D3D12 convention: fragment samplers use space2.

Texture2D    Tex     : register(t0, space2);
SamplerState Samp    : register(s0, space2);

struct PSInput {
    float4 position : SV_POSITION;
    float2 uv       : COLOR0;
};

float4 main(PSInput input) : SV_TARGET {
    return Tex.Sample(Samp, input.uv);
}
