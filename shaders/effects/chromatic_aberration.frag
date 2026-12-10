#include <flutter/runtime_effect.glsl>
precision mediump float;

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

uniform float u_amount;
uniform float u_start;
uniform float u_normalize;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  const int samples = 64;
  float rStrength = 1.0;
  float gStrength = 1.5;
  float bStrength = 2.0;

  vec4 accumulator = vec4(0.0);
  float normalizedValue = length((uv - 0.5) * 2.0);
  float strength = clamp((normalizedValue - u_start) * (1.0 / (1.0 - u_start)), 0.0, 1.0);
  vec2 vector = (u_normalize > 0.5 ? normalize(uv - vec2(0.5)) : uv - vec2(0.5));
  vec2 velocity = vector * strength * u_amount;
  vec2 rOffset = -vector * strength * (u_amount * rStrength);
  vec2 gOffset = -vector * strength * (u_amount * gStrength);
  vec2 bOffset = -vector * strength * (u_amount * bStrength);

  for (int i = 0; i < samples; i++) {
    accumulator.r += sampleInput(uv + rOffset).r;
    rOffset -= velocity / float(samples);
    accumulator.g += sampleInput(uv + gOffset).g;
    gOffset -= velocity / float(samples);
    accumulator.b += sampleInput(uv + bOffset).b;
    bOffset -= velocity / float(samples);
  }

  frag_color = vec4(vec3(accumulator / float(samples)), 1.0);
}
