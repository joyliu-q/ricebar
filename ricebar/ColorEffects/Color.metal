//
//  Color.metal
//  ricebar
//
//  Created by Joy Liu on 11/16/24.
//

#include <metal_stdlib>
using namespace metal;

float oscillate(float f) {
    return 0.5 * (sin(f) + 1);
}

[[ stitchable ]]
half4 color(
    float2 position,
    half4 color
) {
    return half4(position.y/245.0, position.y/50.0, position.x/255.0, 1.0);
}


[[ stitchable ]]
half4 sizeAwareColor(float2 position, half4 color, float2 size) {
    return half4(position.x/size.x, position.y/size.y, position.x/size.y, 1.0);
}

[[ stitchable ]]
half4 timeVaryingColor_old(float2 position, half4 color, float2 size, float time) {
    return half4(0.0, oscillate(time + (2 * M_PI_F * position.x / size.x)), 0.0, 1.0);
}

[[ stitchable ]]
half4 timeVaryingColor(float2 position, half4 color, float2 size, float time, float4 baseColor) {
    float t = oscillate(time * 0.5 + (M_PI_F * position.x / size.x));
    
    // Smooth color transition with gamma correction
    half3 darkColor = half3(baseColor.rgb) * 0.3;
    half3 brightColor = half3(baseColor.rgb) * 1.5;
    half3 result = mix(darkColor, brightColor, pow(t, 2.2));
    
    return half4(result, baseColor.a);
}


[[ stitchable ]]
half4 timeVaryingColorLight(float2 position, half4 color, float2 size, float time) {
    half oscillation = oscillate(time + (4 * M_PI_F * position.x / size.x));
    
    return half4(
        color.r * oscillation * 3,
        color.g * oscillation * 2,
        color.b * oscillation * 4,
        color.a
    );
}

[[ stitchable ]]
half4 hoverShimmer(float2 position, half4 color, float2 size, float time, float intensity) {
    float wave = sin(position.x * 0.05 - time * 4.0) * 0.5 + 0.5;
    float glow = pow(wave, 2.0) * intensity;
    
    float edgeDist = min(min(position.x, size.x - position.x), min(position.y, size.y - position.y));
    float edgeGlow = smoothstep(0.0, 15.0, edgeDist) * (1.0 - smoothstep(15.0, 30.0, edgeDist));
    
    half3 shimmerColor = half3(0.4, 0.8, 1.0);
    half3 result = color.rgb + shimmerColor * glow * 0.4 + shimmerColor * edgeGlow * intensity * 0.3;
    
    return half4(result, color.a);
}

[[ stitchable ]]
half4 noiseGrain(float2 position, half4 color, float time, float intensity) {
    float noise = fract(sin(dot(position + time * 0.1, float2(12.9898, 78.233))) * 43758.5453);
    half grain = (noise - 0.5) * intensity;
    return half4(color.rgb + grain, color.a);
}

[[ stitchable ]]
half4 innerHighlight(float2 position, half4 color, float2 size, float highlightStrength) {
    float normalizedY = position.y / size.y;
    float topHighlight = smoothstep(0.0, 0.3, 1.0 - normalizedY) * highlightStrength;
    float bottomShadow = smoothstep(0.0, 0.4, normalizedY) * highlightStrength * 0.3;
    
    half3 result = color.rgb + topHighlight - bottomShadow;
    return half4(result, color.a);
}

[[ stitchable ]]
half4 macOSMaterial(float2 position, half4 color, float2 size, float time, float4 tintColor) {
    float noise = fract(sin(dot(position + time * 0.05, float2(12.9898, 78.233))) * 43758.5453);
    half grain = (noise - 0.5) * 0.015;
    
    float normalizedY = position.y / size.y;
    float highlight = smoothstep(0.0, 0.25, 1.0 - normalizedY) * 0.08;
    
    half3 tinted = color.rgb * half3(tintColor.rgb);
    half3 result = tinted + grain + highlight;
    
    return half4(result, color.a);
}

