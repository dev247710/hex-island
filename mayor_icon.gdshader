shader_type canvas_item;

// The icon uses the open-eyed portrait from the welcome animation.
uniform vec2 origin = vec2(115.0, 0.0);
void fragment() {
	vec2 p = (UV / TEXTURE_PIXEL_SIZE - origin) / 450.0 - 0.5;
	float radius = length(p);
	float edge = fwidth(radius);
	vec3 brass = mix(vec3(0.70, 0.39, 0.12), vec3(1.0, 0.88, 0.55), 0.5 - p.y);
	vec3 face = mix(vec3(0.06, 0.19, 0.22), COLOR.rgb, COLOR.a);
	COLOR = vec4(mix(face, brass, smoothstep(0.455, 0.455 + edge, radius)),
		1.0 - smoothstep(0.5 - edge, 0.5, radius));
}
