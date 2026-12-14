shader_type spatial;
render_mode cull_disabled;

uniform float vocalEnergy = 0.0;
uniform float songTime = 0.0;

void fragment() {
	vec2 p = UV * vec2(51.0, 47.0);
	float ripple = sin(p.x * 1.8 + songTime * 1.1) * sin(p.y * 1.4 - songTime * 0.7);
	float sheen = smoothstep(0.72, 0.96, ripple);
	ALBEDO = mix(vec3(0.29, 0.70, 0.69), vec3(0.71, 0.88, 0.79), sheen * 0.40 + vocalEnergy * 0.035);
	ROUGHNESS = 0.48;
	METALLIC = 0.06;
}
