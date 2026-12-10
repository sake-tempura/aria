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

uniform vec2 u_offset;
uniform vec2 u_scale;
uniform float u_ellipse;
uniform float u_angle;
uniform float u_radius;

const float PI = 3.141592653589793;
const float goldenAngle = 2.39996323;
const int sampleCount = 256;
const float sampleCountF = float(sampleCount);

float rand(vec2 value) {
  return fract(sin(dot(value, vec2(12.9898, 78.233))) * 43758.5453);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / u_resolution;
  float angle = -(u_angle * PI);
  float aspect = u_resolution.x / max(u_resolution.y, 1.0);
  vec2 centeredUv = uv - vec2(0.5) - u_offset;
  vec2 scaledUv = vec2(centeredUv.x * aspect, centeredUv.y);
  vec2 rotatedScaledUv = vec2(
    scaledUv.x * cos(angle) - scaledUv.y * sin(angle),
    scaledUv.x * sin(angle) + scaledUv.y * cos(angle)
  );
  vec2 rotatedUv = vec2(rotatedScaledUv.x / aspect, rotatedScaledUv.y) + u_offset;

  bool inside = false;
  if (u_ellipse > 0.5) {
    vec2 norm = (rotatedUv - u_offset) / u_scale;
    inside = dot(norm, norm) <= 1.0;
  } else {
    inside = rotatedUv.x > u_offset.x - u_scale.x && rotatedUv.x < u_offset.x + u_scale.x && rotatedUv.y > u_offset.y - u_scale.y && rotatedUv.y < u_offset.y + u_scale.y;
  }

  vec4 outputColor = sampleInput(uv);
  if (inside) {
    vec4 result = vec4(0.0);
    float totalSamples = 0.0;
    float jitter = rand(uv);
    for (int i = 0; i < sampleCount; i++) {
      float fi = float(i);
      float radius = sqrt((fi + 0.5) / sampleCountF);
      float theta = (fi + jitter) * goldenAngle;
      vec2 direction = vec2(cos(theta), sin(theta));
      vec2 offset = direction * (u_radius * radius);
      float weight = exp(-radius * radius * 4.0);
      result += sampleInput(uv + offset) * weight;
      totalSamples += weight;
    }
    outputColor = result / totalSamples;
  }
  frag_color = outputColor;
}
