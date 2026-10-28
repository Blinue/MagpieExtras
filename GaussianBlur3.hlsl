//!MAGPIE EFFECT
//!VERSION 4

// 默认值来自 https://github.com/libretro/common-shaders/blob/9c0d839a19651dffc9898da7673574a20fb39415/include/blur-functions.h#L161
// 这个默认值使得多次应用本效果等价于一次范围更大的高斯模糊。
//!PARAMETER
//!LABEL Sigma
//!DEFAULT 0.85
//!MIN 0
//!MAX 2
//!STEP 0.01
float sigma;

//!TEXTURE
Texture2D INPUT;

//!TEXTURE
//!WIDTH INPUT_WIDTH
//!HEIGHT INPUT_HEIGHT
Texture2D OUTPUT;

//!SAMPLER
//!FILTER POINT
SamplerState sam;

//!PASS 1
//!IN INPUT
//!OUT OUTPUT
//!BLOCK_SIZE 16
//!NUM_THREADS 8, 8

void Pass1(uint2 blockStart, uint3 threadId) {
	uint2 gxy = blockStart + (threadId.xy << 1);
	float2 inputPt = GetInputPt();
	uint i, j;
	
	float3 src[4][4];
	[unroll]
	for (i = 0; i <= 2; i += 2) {
		[unroll]
		for (j = 0; j <= 2; j += 2) {
			float2 tpos = (gxy + uint2(i, j)) * inputPt;
			float4 sr = INPUT.GatherRed(sam, tpos);
			float4 sg = INPUT.GatherGreen(sam, tpos);
			float4 sb = INPUT.GatherBlue(sam, tpos);

			// w z
			// x y
			src[i][j] = float3(sr.w, sg.w, sb.w);
			src[i][j + 1] = float3(sr.x, sg.x, sb.x);
			src[i + 1][j] = float3(sr.z, sg.z, sb.z);
			src[i + 1][j + 1] = float3(sr.y, sg.y, sb.y);
		}
	}
	
	// 防止除以零
	float denomInv = 0.5 / max(sigma * sigma, 1e-5);
	// x: 边的权重
	// y: 角的权重
	float2 weights = exp(float2(-1.0, -2.0) * denomInv);
	float weightSumInv = 1.0 / (1.0 + 4.0 * (weights.x + weights.y));
	
	[unroll]
	for (i = 1; i <= 2; ++i) {
		[unroll]
		for (j = 1; j <= 2; ++j) {
			float3 sum =
				weights.y * src[i - 1][j - 1] +
				weights.x * src[i - 1][j] +
				weights.y * src[i - 1][j + 1] +
				weights.x * src[i][j - 1] +
				src[i][j] +
				weights.x * src[i][j + 1] +
				weights.y * src[i + 1][j - 1] +
				weights.x * src[i + 1][j] +
				weights.y * src[i + 1][j + 1];
			
			OUTPUT[gxy + uint2(i - 1, j - 1)] = float4(sum * weightSumInv, 1.0);
		}
	}
}
