#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_resolution;
uniform sampler2D u_texture;

out vec4 frag_color;

vec2 mirrorUv(vec2 uv) {
  vec2 a = abs(uv);
  vec2 f = floor(a);
  vec2 fraction = a - f;
  vec2 odd = mod(f, vec2(2.0));
  return mix(fraction, vec2(1.0) - fraction, odd);
}

vec4 sampleInput(vec2 uv) {
  return texture(u_texture, mirrorUv(uv));
}

uniform float u_threshold;
uniform float u_strength;
uniform float u_radius;
uniform float u_additiveBlend;

const int sampleCount = 256;
const float goldenAngle = 2.39996323;
const float thresholdSoftness = 0.05;

vec3 extractHighlight(vec4 color) {
  float brightness = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
  float highlight = smoothstep(
    u_threshold - thresholdSoftness,
    u_threshold + thresholdSoftness,
    brightness
  );
  return color.rgb * (highlight * color.a);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  vec4 color = sampleInput(uv);
  vec3 blended = color.rgb;
  if (u_strength != 0.0 && color.a != 0.0) {
    vec2 radius = u_radius * min(u_resolution.x, u_resolution.y) / u_resolution;
    vec3 glow = extractHighlight(color);
    float totalWeight = 1.0;
    for (int i = 0; i < sampleCount; i++) {
      float distanceSquared = (float(i) + 0.5) / float(sampleCount);
      float angle = float(i) * goldenAngle;
      vec2 direction = vec2(cos(angle), sin(angle));
      vec2 offset = direction * sqrt(distanceSquared) * radius;
      float weight = exp(-4.0 * distanceSquared);
      glow += extractHighlight(sampleInput(uv + offset)) * weight;
      totalWeight += weight;
    }

    glow *= u_strength / totalWeight;
    blended = u_additiveBlend > 0.5
        ? min(color.rgb + glow, vec3(1.0))
        : color.rgb + (1.0 - color.rgb) * glow;
  }
  frag_color = vec4(blended, color.a);
}
