shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix, unshaded;

// Zero-texture procedural spatial shader for the minimalist 186-192s
// Crystal Cathedral glass walls and receding Freedom Door light curtain.
uniform float uOpen : hint_range(0.0, 1.0) = 1.0;
uniform float uLockStage : hint_range(0.0, 3.0) = 0.0;
uniform float uBeatFlash : hint_range(0.0, 1.0) = 0.0;
uniform float uSongTime = 190.0;
uniform float uSideSign = 1.0;
// 0.0 = serene frosted-etched crystal cathedral glass wall, 2.0 = freedom door light curtain
uniform float uStyleMode = 0.0;

varying vec2 vUv;
varying vec4 vColor;

void vertex() {
	vUv = UV;
	vColor = COLOR;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndv = abs(dot(n, v));
	float fres = pow(1.0 - ndv, 3.1);
	float sharpFres = pow(1.0 - ndv, 5.0);

	if (uStyleMode > 1.5) {
		// Freedom Door radiant white-cyan light portal & receding light veil
		float edgeX = min(vUv.x, 1.0 - vUv.x);
		float edgeY = min(vUv.y, 1.0 - vUv.y);
		float frameGlow = 1.0 - smoothstep(0.0, 0.11, min(edgeX, edgeY));
		float vFade = smoothstep(0.0, 0.16, vUv.y) * smoothstep(1.0, 0.06, vUv.y);
		float shimmer = 0.90 + 0.10 * sin(vUv.y * 8.0 - uSongTime * 2.6);
		vec3 doorCol = mix(vec3(0.78, 0.96, 1.0), vec3(1.0, 0.99, 0.95), 0.60 + frameGlow * 0.34);
		ALBEDO = doorCol * (1.02 + frameGlow * 0.36) * shimmer;
		float a = (0.14 + 0.30 * vFade + 0.34 * frameGlow + 0.14 * fres) * uOpen;
		ALPHA = clamp(a, 0.0, 0.70);
	} else {
		// Serene minimalist cathedral Fresnel glass wall:
		// whisper-transparent head-on (<= 0.03), soft grazing rose-gold/lilac sheen + delicate engraved heart curves
		float lockNorm = clamp(uLockStage / 3.0, 0.0, 1.0);
		vec2 bayUv = vec2(fract(vUv.x), clamp(vUv.y, 0.0, 1.0));

		// Delicate frosted-crystal implicit heart curve: (x^2 + y^2 - 1)^3 - x^2 * y^3 = 0
		vec2 p = vec2((bayUv.x - 0.5) * 3.15, (bayUv.y - 0.48) * 2.75);
		float r2 = dot(p, p) - 1.0;
		float fVal = r2 * r2 * r2 - p.x * p.x * p.y * p.y * p.y;
		vec2 grad = vec2(
			6.0 * p.x * r2 * r2 - 2.0 * p.x * p.y * p.y * p.y,
			6.0 * p.y * r2 * r2 - 3.0 * p.x * p.x * p.y * p.y
		);
		float dist = abs(fVal) / max(length(grad), 0.16);
		float heartLine = 1.0 - smoothstep(0.010, 0.038, dist);
		float heartMist = (1.0 - smoothstep(0.03, 0.15, dist)) * (0.12 + 0.14 * lockNorm + 0.14 * uBeatFlash);

		// Soft architectural top & bottom crystal edge bevels (no busy gridlines!)
		float topRim = 1.0 - smoothstep(0.0, 0.042, 1.0 - bayUv.y);
		float botRim = 1.0 - smoothstep(0.0, 0.030, bayUv.y);
		float baySeam = (1.0 - smoothstep(0.0, 0.016, min(bayUv.x, 1.0 - bayUv.x))) * 0.45;
		float rimMask = clamp(topRim * 0.92 + botRim * 0.48 + baySeam, 0.0, 1.0);

		// Restrained vertical breath glow on LO-O-OVE beats (calm, never harsh strobe)
		float breathWave = 0.85 + 0.15 * sin(bayUv.y * 5.0 - uSongTime * 2.2);

		// Harmonious cathedral crystal palette: soft amethyst-lilac -> warm rose-gold -> solemn ruby glow
		vec3 lilacGlass = vec3(0.72, 0.50, 0.90);
		vec3 roseGlass = vec3(0.96, 0.56, 0.74);
		vec3 roseGold = vec3(1.0, 0.80, 0.64);
		vec3 rubyHeart = vec3(0.98, 0.34, 0.58);

		vec3 baseCol = mix(roseGlass, lilacGlass, 0.46 - 0.18 * uSideSign + 0.18 * bayUv.y);
		vec3 edgeCol = mix(roseGold, rubyHeart, 0.24 + lockNorm * 0.44 + uBeatFlash * 0.18);
		vec3 etchCol = mix(vec3(1.0, 0.90, 0.80), vec3(1.0, 0.52, 0.72), 0.28 + lockNorm * 0.38);

		vec3 col = mix(baseCol, edgeCol, clamp(fres * 0.88 + rimMask * 0.55, 0.0, 1.0));
		col = mix(col, etchCol, clamp(heartLine * 0.85 + topRim * 0.65, 0.0, 1.0));
		col *= (0.90 + sharpFres * 0.28 + uBeatFlash * 0.24 + lockNorm * 0.10) * breathWave;

		// Smooth top & bottom feathering so the crystal panes feel airy and weightless
		float verticalFeather = smoothstep(0.0, 0.04, bayUv.y) * smoothstep(1.0, 0.94, bayUv.y);
		float interiorAlpha = 0.018 + 0.008 * lockNorm;
		float fresAlpha = fres * (0.20 + 0.06 * lockNorm + 0.08 * uBeatFlash);
		float etchAlpha = heartLine * (0.26 + 0.14 * lockNorm + 0.12 * uBeatFlash) + heartMist * 0.08 + rimMask * (0.20 + 0.10 * uBeatFlash);
		float rawAlpha = (interiorAlpha + fresAlpha + etchAlpha) * mix(1.0, verticalFeather, 0.45) * uOpen;

		ALBEDO = col;
		ALPHA = clamp(rawAlpha, 0.0, 0.36);
	}
}
