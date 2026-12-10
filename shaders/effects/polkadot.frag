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
uniform float u_majorRadius;
uniform float u_majorOpacity;
uniform float u_minorDivisions;
uniform float u_minorRadius;
uniform float u_minorOpacity;
uniform vec3 u_color;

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

  vec4 outputColor = color;
  float majorCell = 1.0 / u_scale;
  float majorModX = mod(rotatedUv.x, majorCell);
  float majorModY = mod(rotatedUv.y, majorCell);
  float majorThreshold = (u_majorRadius / 2.0) / u_scale;
  bool majorInside =
    length(vec2(majorModX, majorModY)) < majorThreshold ||
    length(vec2(majorCell - majorModX, majorModY)) < majorThreshold ||
    length(vec2(majorModX, majorCell - majorModY)) < majorThreshold ||
    length(vec2(majorCell - majorModX, majorCell - majorModY)) < majorThreshold;
  if (majorInside) {
    outputColor = vec4(
      mix(color.r, u_color.r, u_majorOpacity),
      mix(color.g, u_color.g, u_majorOpacity),
      mix(color.b, u_color.b, u_majorOpacity),
      color.a
    );
  } else {
    float minorCell = 1.0 / u_scale / u_minorDivisions;
    float minorModX = mod(rotatedUv.x, minorCell);
    float minorModY = mod(rotatedUv.y, minorCell);
    float minorThreshold = (u_minorRadius / 2.0) / (u_minorDivisions * u_scale);
    bool minorInside =
      length(vec2(minorModX, minorModY)) < minorThreshold ||
      length(vec2(minorCell - minorModX, minorModY)) < minorThreshold ||
      length(vec2(minorModX, minorCell - minorModY)) < minorThreshold ||
      length(vec2(minorCell - minorModX, minorCell - minorModY)) < minorThreshold;
    if (minorInside) {
      outputColor = vec4(
        mix(color.r, u_color.r, u_minorOpacity),
        mix(color.g, u_color.g, u_minorOpacity),
        mix(color.b, u_color.b, u_minorOpacity),
        color.a
      );
    }
  }

  frag_color = outputColor;
}
