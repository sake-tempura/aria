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

uniform float u_h;
uniform float u_v;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  if (u_h < -0.5 && uv.x > 0.5) uv.x = 1.0 - uv.x;
  if (u_h > 0.5 && uv.x < 0.5) uv.x = 1.0 - uv.x;
  if (u_v < -0.5 && uv.y > 0.5) uv.y = 1.0 - uv.y;
  if (u_v > 0.5 && uv.y < 0.5) uv.y = 1.0 - uv.y;
  frag_color = sampleInput(uv);
}
