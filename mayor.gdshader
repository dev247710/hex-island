shader_type canvas_item;

uniform float blink : hint_range(0.0, 1.0);
// Open-frame eye centers and radii in sheet pixels.
uniform vec4 left_eye = vec4(335.0,183.0,44.0,30.0);
uniform vec4 right_eye = vec4(432.0,166.0,34.0,27.0);
uniform vec2 closed_offset = vec2(1447.0,0.0);

float eyelid(vec2 p, vec4 eye) {
	vec2 d = (p - eye.xy) / eye.zw;
	float mask = 1.0 - smoothstep(0.67, 1.0, length(d));
	return mask * (1.0 - smoothstep(-1.1, -0.7, d.y - blink * 2.1));
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (blink > 0.0) {
		vec2 p = UV / TEXTURE_PIXEL_SIZE;
		float eyes = max(eyelid(p,left_eye), eyelid(p,right_eye));
		vec3 shut = texture(TEXTURE, UV + closed_offset * TEXTURE_PIXEL_SIZE).rgb;
		base.rgb = mix(base.rgb, shut, eyes);
	}
	COLOR = base;
}
