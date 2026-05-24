// Animated vertex shader: rotates the triangle around its center and
// breathes its scale. Driven by a per-frame uniform buffer.
//
// SDL_PushGPUVertexUniformData(*cmd, 0, ...) pushes data into register b0.
// num_uniform_buffers in the SDL_GPUShaderCreateInfo must be at least 1.

// SDL_gpu D3D12 backend convention: VS uniform buffers live in space1.
cbuffer VertUniforms : register(b0, space1) {
    float time;     // seconds since start
    float scale;    // breathing scale factor
    float pad0;
    float pad1;
};

struct VSInput {
    float3 position : TEXCOORD0;   // matches location 0
    float3 color    : TEXCOORD1;   // matches location 1
};

struct VSOutput {
    float4 position : SV_POSITION;
    float3 color    : COLOR0;
};

VSOutput main(VSInput input) {
    VSOutput output;

    // Rotate around Z
    float c = cos(time);
    float s = sin(time);
    float2 rotated = float2(
        input.position.x * c - input.position.y * s,
        input.position.x * s + input.position.y * c
    );

    output.position = float4(rotated * scale, input.position.z, 1.0);
    output.color    = input.color;
    return output;
}
