shader_type canvas_item;
uniform sampler2D empty_pedestals : source_color, filter_linear;
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec4 cleaned = texture(empty_pedestals, UV);
	// Keep the original approved header, altar, right frame and footer.
	// The inpainted image is used only where the reference has baked-in characters.
	float mask = smoothstep(0.165, 0.195, UV.y) *
		(1.0 - smoothstep(0.623, 0.657, UV.y)) *
		(1.0 - smoothstep(0.719, 0.742, UV.x));
	COLOR = mix(original, cleaned, mask);
}
