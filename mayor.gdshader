shader_type canvas_item;

uniform float blink : hint_range(0.0, 1.0);

// All landmarks are in pixels of the first portrait on the three-frame strip.
float oval(vec2 p, vec2 center, vec2 radii) {
	return 1.0 - smoothstep(0.67, 1.0, length((p - center) / radii));
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 base = texture(TEXTURE, UV);
	float eyes = max(oval(p, vec2(335.0, 183.0), vec2(44.0, 30.0)),
	                 oval(p, vec2(432.0, 166.0), vec2(34.0, 27.0)));
	if (eyes > 0.0 && blink > 0.0) {
		vec3 shut = texture(TEXTURE, UV + vec2(1447.0, 0.0) * TEXTURE_PIXEL_SIZE).rgb;
		// A moving soft lid covers the iris from the brow down.
		float line = p.y + 0.18 * (p.x - 335.0);
		float lid = 1.0 - smoothstep(143.0 + blink*80.0, 159.0 + blink*80.0, line);
		base.rgb = mix(base.rgb, shut, eyes*lid);
	}
	COLOR = base;
}
