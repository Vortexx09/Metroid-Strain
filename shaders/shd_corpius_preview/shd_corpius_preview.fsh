varying vec2 v_vTexcoord;
varying vec4 v_vColour;

void main() {
    vec4 pixel = texture2D(gm_BaseTexture, v_vTexcoord);
    float brightness = max(pixel.r, max(pixel.g, pixel.b));
    // The provisional silhouettes are darker than the light grey paper.
    pixel.a *= 1.0 - smoothstep(0.56, 0.73, brightness);
    gl_FragColor = pixel * v_vColour;
}
