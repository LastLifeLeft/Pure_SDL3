// Vertex shader for the depth-tested rotating cube.
// Vertex input: position (TEXCOORD0) + color (TEXCOORD1).
// Output: clip-space position (SV_POSITION) + interpolated color (COLOR0).
// Uniform: a 4x4 model+ortho matrix built on the CPU and uploaded each frame.
//
// `row_major` tells HLSL that the matrix is laid out row-by-row in the CB,
// which matches the way we write it from PureBasic (m00, m01, m02, m03, m10, ...).

cbuffer VertUniforms : register(b0, space1) {
    row_major float4x4 mvp;
};

struct VSInput {
    float3 position : TEXCOORD0;
    float3 color    : TEXCOORD1;
};

struct VSOutput {
    float4 position : SV_POSITION;
    float3 color    : COLOR0;
};

VSOutput main(VSInput input) {
    VSOutput o;
    o.position = mul(mvp, float4(input.position, 1.0));
    o.color    = input.color;
    return o;
}
