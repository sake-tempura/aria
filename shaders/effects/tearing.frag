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
uniform float u_shiftStrengths[128];
uniform float u_shiftOrigins[128];
uniform float u_shiftHeights[128];
uniform float u_channelShift;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  float v = 0.0;
  for (int i = 0; i < 128; i++) {
    if (float(i) < u_amount && uv.y > (u_shiftOrigins[i] - u_shiftHeights[i]) && uv.y < (u_shiftOrigins[i] + u_shiftHeights[i])) {
      v += u_shiftStrengths[i];
    }
  }
  float r = sampleInput(vec2(uv.x + (v * (1.0 + u_channelShift)), uv.y)).r;
  float g = sampleInput(vec2(uv.x + v, uv.y)).g;
  float b = sampleInput(vec2(uv.x + (v * (1.0 + (u_channelShift / 2.0))), uv.y)).b;
  float a = sampleInput(vec2(uv.x + v, uv.y)).a;
  frag_color = vec4(r, g, b, a);
}
