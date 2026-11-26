#version 300 es
precision mediump float;
in vec2 vUv;
uniform sampler2D uTex;
uniform float uAlpha;
uniform float uTime;
out vec4 color;
void main() {
    vec4 c = texture(uTex, vUv);
    float pulse = 0.75 + 0.25 * sin(uTime * 3.0);
    color = vec4(c.rgb * pulse, c.a * uAlpha);
}
