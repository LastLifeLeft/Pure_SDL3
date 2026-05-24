// Vertex shader for the textured quad.
// Vertex input: position (TEXCOORD0) + uv (TEXCOORD1).
// Output: SV_POSITION + uv (COLOR0) passed to the fragment shader.
// Uniform: time (rotation around Z).

cbuffer VertUniforms : register(b0, space1) {
    float time;
    float pad0, pad1, pad2;
};

struct VSInput {
    float3 position : TEXCOORD0;
    float2 uv       : TEXCOORD1;
};

struct VSOutput {
    float4 position : SV_POSITION;
    float2 uv       : COLOR0;
};

VSOutput main(VSInput input) {
    VSOutput output;

    float c = cos(time);
    float s = sin(time);
    float2 rotated = float2(
        input.position.x * c - input.position.y * s,
        input.position.x * s + input.position.y * c
    );

    output.position = float4(rotated, input.position.z, 1.0);
    output.uv       = input.uv;
    return output;
}
