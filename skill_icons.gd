extends RefCounted

# Use the equipment silhouettes and relief, with a shared antique metal finish.
static func finish() -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="""
shader_type canvas_item;
void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 2.0;
	vec4 upper = texture(TEXTURE, UV - step_uv);
	vec4 lower = texture(TEXTURE, UV + step_uv);
	vec3 weights = vec3(.3,.58,.12);
	float relief = dot(lower.rgb - upper.rgb, weights);
	float tone = dot(src.rgb,weights) * .92 + .11 + relief*.26;
	tone += (lower.a-upper.a)*.35;
	vec3 bronze = mix(vec3(.21,.11,.07),vec3(.65,.39,.17),smoothstep(.02,.42,tone));
	vec3 gold = mix(bronze,vec3(.98,.76,.40),smoothstep(.39,.66,tone));
	vec3 metal = mix(gold,vec3(1.,.96,.78),smoothstep(.65,.95,tone));
	COLOR = vec4(metal,src.a);
}
"""
	return material

