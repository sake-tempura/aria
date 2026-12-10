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

uniform float u_phase;
uniform float u_frequency;
uniform float u_strength;
uniform float u_direction;

const float PI = 3.141592653589793;
const float HALF_PI = 1.5707963267948966;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  float v = u_direction < 0.5
    ? sin((HALF_PI + (u_phase * PI) - (u_frequency / 2.0)) + uv.y * u_frequency) * u_strength
    : sin((HALF_PI + (u_phase * PI) - (u_frequency / 2.0)) + uv.x * u_frequency) * u_strength;
  frag_color = u_direction < 0.5
    ? sampleInput(vec2(uv.x + v, uv.y))
    : sampleInput(vec2(uv.x, uv.y + v));
}
