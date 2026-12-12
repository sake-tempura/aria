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

uniform float u_strength;
uniform float u_radius;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  vec4 color = sampleInput(uv);
  float distanceFromCenter = length(uv * 2.0 - 1.0);
  float darkness = u_strength * smoothstep(u_radius, sqrt(2.0), distanceFromCenter);
  frag_color = vec4(color.rgb * (1.0 - darkness), color.a);
}
