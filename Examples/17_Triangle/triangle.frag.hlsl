// Fragment shader: multiply the interpolated color by a brightness uniform.
// SDL_PushGPUFragmentUniformData(*cmd, 0, ...) -> register b0.

// SDL_gpu D3D12 backend convention: PS uniform buffers live in space3.
cbuffer FragUniforms : register(b0, space3) {
    float brightness;   // 0.5..1.0 pulsing
    float pad0;
    float pad1;
    float pad2;
};

struct PSInput {
    float4 position : SV_POSITION;
    float3 color    : COLOR0;
};

float4 main(PSInput input) : SV_TARGET {
    return float4(input.color * brightness, 1.0);
}
