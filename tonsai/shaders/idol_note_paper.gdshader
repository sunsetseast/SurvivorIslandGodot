shader_type spatial;
render_mode cull_disabled;
uniform sampler2D original_note : source_color, filter_linear_mipmap;
uniform sampler2D blank_paper : source_color, filter_linear_mipmap;
uniform float heading_end = 0.225;
void fragment() {
    // Preserve the supplied heading; never display illustrative unconfigured rules.
    vec3 heading = texture(original_note, UV).rgb;
    vec3 paper = texture(blank_paper, UV).rgb;
    ALBEDO = mix(heading, paper, step(heading_end, UV.y));
    ROUGHNESS = 0.88;
}
