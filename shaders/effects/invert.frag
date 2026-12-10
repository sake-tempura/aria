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

uniform float u_r;
uniform float u_g;
uniform float u_b;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  vec4 color = sampleInput(uv);
  frag_color = vec4(
    u_r > 0.5 ? 1.0 - color.r : color.r,
    u_g > 0.5 ? 1.0 - color.g : color.g,
    u_b > 0.5 ? 1.0 - color.b : color.b,
    color.a
  );
}
