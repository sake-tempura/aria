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

uniform float u_rMax;
uniform float u_rMin;
uniform float u_gMax;
uniform float u_gMin;
uniform float u_bMax;
uniform float u_bMin;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  vec4 color = sampleInput(uv);
  frag_color = vec4(
    min(max(color.r, u_rMin), u_rMax),
    min(max(color.g, u_gMin), u_gMax),
    min(max(color.b, u_bMin), u_bMax),
    color.a
  );
}
