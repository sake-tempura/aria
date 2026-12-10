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

uniform float u_angle;
uniform float u_scale;
uniform vec3 u_color;
uniform float u_opacity;

const float PI = 3.141592653589793;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  vec4 color = sampleInput(uv);
  float xRatio = max(u_resolution.x / u_resolution.y, 1.0);
  float yRatio = max(u_resolution.y / u_resolution.x, 1.0);
  float angle = -(u_angle * PI);
  vec2 centeredUv = (uv - vec2(0.5)) * vec2(xRatio, yRatio);
  vec2 rotatedUv = vec2(
    centeredUv.x * cos(angle) - centeredUv.y * sin(angle),
    centeredUv.x * sin(angle) + centeredUv.y * cos(angle)
  );
  float modResult = mod(floor(u_scale * rotatedUv.x) + floor(u_scale * rotatedUv.y), 2.0);
  float cellActive = max(sign(modResult), 0.0);
  frag_color = vec4(
    mix(color.r, u_color.r, cellActive * u_opacity),
    mix(color.g, u_color.g, cellActive * u_opacity),
    mix(color.b, u_color.b, cellActive * u_opacity),
    color.a
  );
}
