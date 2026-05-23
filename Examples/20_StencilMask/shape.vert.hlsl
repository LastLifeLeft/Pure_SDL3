// Shared vertex shader: 2D position + UV, transformed by a row-major matrix.

cbuffer VertUniforms : register(b0, space1) {
    row_major float4x4 mvp;
};

struct VSInput {
    float2 position : TEXCOORD0;
    float2 uv       : TEXCOORD1;
};

struct VSOutput {
    float4 position : SV_POSITION;
    float2 uv       : COLOR0;
};

VSOutput main(VSInput input) {
    VSOutput o;
    o.position = mul(mvp, float4(input.position, 0.0, 1.0));
    o.uv       = input.uv;
    return o;
}
