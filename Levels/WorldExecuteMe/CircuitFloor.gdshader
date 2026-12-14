shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

// T07: Sunken (-2.4m) Ch.03B STIMULATIONS neural-circuit web + circular junction nodes + glowing square sockets
// Strict 0 texture samples (pure analytical ALU), Godot 4.7 Forward Mobile.
uniform vec4 circuit_color : source_color = vec4(0.24, 0.86, 0.96, 1.0);
uniform vec4 node_gold : source_color = vec4(0.96, 0.74, 0.30, 1.0);
uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse : hint_range(0.0, 1.0) = 0.0;

varying highp vec3 world_position;
varying vec2 local_uv;

highp float hash21(highp vec2 p) {
	highp vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_uv = UV;
}

void fragment() {
	highp vec2 p = world_position.xz * 0.17;
	highp vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	float aa = max(length(fwidth(p)), 0.012);

	// Interlocking orthogonal + 45-deg neural trace lattice
	float hSeed = hash21(id);
	float ortho = min(abs(f.x), abs(f.y));
	float diag = (hSeed > 0.5) ? abs(f.x - f.y) * 0.7071 : abs(f.x + f.y) * 0.7071;
	float traceLine = 1.0 - smoothstep(0.010, 0.026 + aa, min(ortho, mix(1.0, diag, step(0.68, hSeed))));

	// Circular junction hub rings + micro glowing square sockets
	float rad = length(f);
	float hubRing = (1.0 - smoothstep(0.015, 0.045 + aa, abs(rad - 0.18))) * step(0.42, hSeed);
	float socketSq = (1.0 - smoothstep(0.045, 0.072 + aa, max(abs(f.x), abs(f.y)))) * step(0.68, hSeed);

	// Rhythmic signal travel along circuit web
	float phase = fract((world_position.x + world_position.z) * 0.07738 - (u_song_time - 0.213) * 1.08333) - 0.5;
	float travel = exp(-phase * phase * 42.0);
	float nearby = 1.0 - smoothstep(26.0, 66.0, length(world_position - CAMERA_POSITION_WORLD));
	float pulse = (0.32 + 0.22 * u_beat_pulse + travel * 0.56) * mix(0.16, 1.0, nearby);

	// Soft vignette fade at panel edges so sunken neural deck melts seamlessly into deep indigo void
	vec2 edgeD = min(local_uv, 1.0 - local_uv);
	float edgeFade = smoothstep(0.0, 0.16, min(edgeD.x, edgeD.y));

	vec3 baseIndigo = vec3(0.018, 0.026, 0.068);
	vec3 col = baseIndigo
		+ circuit_color.rgb * (traceLine * 0.14 + hubRing * 0.22) * pulse
		+ node_gold.rgb * (socketSq * 0.42 + hubRing * travel * 0.14) * pulse;

	ALBEDO = col;
	ALPHA = edgeFade * 0.94;
}
