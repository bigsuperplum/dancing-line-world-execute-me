shader_type spatial;
render_mode cull_back;

// ============================================================================
// ExecutionScreen.gdshader — World.Execute(Me) v26 Outer-Ring Monolith Display
// Strict 0 texture samples (pure analytical ALU), Godot 4.7 Forward Mobile.
// Recessed (-0.38m) smoked tempered glass panel with:
//   - Anti-dead-black smoked steel-blue (#0e141f) -> dark crimson (#220b10) glass
//   - Crisp Fresnel glass edge reflections + inner recess bevel AO
//   - 96-line distance-antialiased CRT scanlines + low-sat micro-noise
//   - 0.18s top-to-bottom molten-red refresh wave on each of the 12 EXECUTION chants
//   - 12 physically divided industrial segment-code slots mapped 1:1 to 147.86-158.21s
//
// UV Contract:
//   Standard Godot QuadMesh UV: (0,0) top-left -> (1,1) bottom-right.
//   Set u_flip_v = true if using a custom bottom-up UV mesh.
// ============================================================================

uniform highp float u_song_time = 147.80;
uniform float u_chant_progress = -1.0;       // < 0.0 auto-derived [0..1] across 147.86..158.21s
uniform float u_chant_pulse : hint_range(0.0, 1.0) = 0.0; // Optional extra pulse (shader auto-pulses on chants)
uniform int u_active_segments = -1;          // < 0 auto-computed 0..12 from u_song_time
uniform float u_intensity : hint_range(0.0, 2.0) = 1.0;
uniform bool u_flip_v = false;

// Per-monolith ID (0..3) so all 4 outer-ring monoliths share ONE ShaderMaterial (0 extra DC)
instance uniform float u_monolith_id = 0.0;

// Exact 12 EXECUTION chant onsets from song_story.json
const float CHANT_TIMES[12] = float[12](
	147.86, 148.98, 149.91, 150.84, 151.73, 152.66,
	153.60, 154.53, 155.45, 156.35, 157.29, 158.21
);

vec3 srgbToLin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

highp float hash21(highp vec2 p) {
	highp vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = vec2(UV.x, u_flip_v ? (1.0 - UV.y) : UV.y);
	// Unconditional derivatives for zero-moiré scanlines and crisp bevels at 40m-75m distance
	float aaU = max(fwidth(uv.x), 0.0015);
	float aaV = max(fwidth(uv.y), 0.0015);

	// ------------------------------------------------------------------------
	// 1. Deterministic 12-Chant Timing State (100% pure function of u_song_time)
	// ------------------------------------------------------------------------
	int autoCount = 0;
	float sinceChant = 99.0;
	for (int i = 0; i < 12; i++) {
		float dt = u_song_time - CHANT_TIMES[i];
		if (dt >= 0.0) {
			autoCount = i + 1;
			sinceChant = dt;
		}
	}
	int activeCount = (u_active_segments >= 0) ? clamp(u_active_segments, 0, 12) : autoCount;
	float autoEscalation = clamp((float(activeCount) / 12.0) * 0.72 + smoothstep(147.80, 158.60, u_song_time) * 0.28, 0.0, 1.0);
	float esc = (u_chant_progress >= 0.0) ? clamp(u_chant_progress, 0.0, 1.0) : autoEscalation;

	// Sharp beat pulse on every chant onset
	float autoPulse = (sinceChant < 1.5) ? exp(-sinceChant * 6.2) : 0.0;
	float pulse = clamp(max(autoPulse, u_chant_pulse), 0.0, 1.0);

	// Standby -> Active boot ramp (hydraulic rise 147.50-147.86s, clean power-down 158.85-158.98s)
	float powerGate = smoothstep(147.50, 147.84, u_song_time) * (1.0 - smoothstep(158.85, 158.98, u_song_time));
	float displayPower = mix(0.28, 1.0, powerGate) * u_intensity;

	// ------------------------------------------------------------------------
	// 2. Smoked Tempered Glass Substrate (Strictly NO dead black #000000!)
	//    Cool steel-blue #0e141f -> smoked dark crimson #220b10
	// ------------------------------------------------------------------------
	vec3 glassSteelBlue = srgbToLin(vec3(0.055, 0.078, 0.122));  // #0e141f
	vec3 glassSmokedRed = srgbToLin(vec3(0.133, 0.043, 0.063));  // #220b10
	vec3 glassCoreTint  = mix(glassSteelBlue, glassSmokedRed, esc);

	// Soft backlit optical depth (center slightly more luminous than outer rim)
	vec2 centered = (uv - vec2(0.5, 0.46)) * vec2(1.15, 1.35);
	float radialGlow = clamp(1.0 - dot(centered, centered) * 0.58, 0.35, 1.0);
	vec3 glassAlbedo = glassCoreTint * (0.85 + 0.65 * radialGlow);

	// Recessed (-0.38m) inner-bezel shadow & metallic chamfer edge
	float borderDist = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float recessShadow = smoothstep(0.0, 0.055, borderDist);
	glassAlbedo *= mix(0.58, 1.0, recessShadow);

	// Keep subtle backlight emission so smoked glass never crushes to dead #000000 in shadows
	vec3 steelBlueGlow = srgbToLin(vec3(0.16, 0.28, 0.42));
	vec3 moltenRedGlow = srgbToLin(vec3(0.76, 0.14, 0.20));
	vec3 accentTint    = mix(steelBlueGlow, moltenRedGlow, smoothstep(0.25, 0.85, esc));
	vec3 em = glassCoreTint * (0.48 + 0.52 * radialGlow) * recessShadow * displayPower;

	// ------------------------------------------------------------------------
	// 3. 96-Line Fine CRT Scanlines & Low-Saturation Micro-Noise
	// ------------------------------------------------------------------------
	float scanAtten = 1.0 - smoothstep(0.004, 0.014, aaV);
	float scanWave = 0.5 + 0.5 * sin(uv.y * 96.0 * 6.2831853);
	float scanShade = mix(1.0, 0.84 + 0.16 * scanWave, 0.65 * scanAtten);
	glassAlbedo *= scanShade;
	em *= mix(1.0, 0.82 + 0.18 * scanWave, 0.55 * scanAtten);

	// Deterministic 24fps subtle phosphor micro-noise (low-sat molten red / cool steel blue)
	highp float frameIdx = floor(u_song_time * 24.0) + u_monolith_id * 19.0;
	highp vec2 grainCell = vec2(floor(uv.x * 160.0), floor(uv.y * 96.0));
	float microNoise = hash21(grainCell + vec2(frameIdx * 1.37, frameIdx * 0.71));
	float noiseSpark = smoothstep(0.78, 0.99, microNoise) * recessShadow;
	vec3 noiseCol = mix(srgbToLin(vec3(0.24, 0.39, 0.54)), srgbToLin(vec3(0.68, 0.16, 0.22)), esc);
	em += noiseCol * (microNoise * 0.045 + noiseSpark * 0.11) * displayPower;

	// ------------------------------------------------------------------------
	// 4. Industrial HUD Framing Lines, Corner Brackets & Subtle Telemetry Grid
	//    Leaves central EXECUTE zone (uv.y 0.24..0.70) clean for 3D typography.
	// ------------------------------------------------------------------------
	float headerRule = (1.0 - smoothstep(0.0015, 0.004 + aaV, abs(uv.y - 0.185))) * step(0.045, uv.x) * step(uv.x, 0.955);
	float footerRule = (1.0 - smoothstep(0.0015, 0.004 + aaV, abs(uv.y - 0.742))) * step(0.045, uv.x) * step(uv.x, 0.955);

	// Subtle architectural faint vertical ticks along top/bottom rail
	float railTicks = (1.0 - smoothstep(0.02, 0.06, abs(fract(uv.x * 24.0) - 0.5)))
		* step(0.05, uv.x) * step(uv.x, 0.95)
		* (step(0.165, uv.y) * step(uv.y, 0.185) + step(0.742, uv.y) * step(uv.y, 0.758));

	// Precision corner L-brackets
	float bx = min(uv.x, 1.0 - uv.x);
	float by = min(uv.y, 1.0 - uv.y);
	float bracketH = (1.0 - smoothstep(0.002, 0.005 + aaV, abs(by - 0.032))) * step(0.024, bx) * step(bx, 0.088);
	float bracketV = (1.0 - smoothstep(0.002, 0.004 + aaU, abs(bx - 0.024))) * step(0.032, by) * step(by, 0.110);
	float brackets = max(bracketH, bracketV);

	vec3 hudSteel = srgbToLin(vec3(0.490, 0.596, 0.710)); // #7d98b5
	vec3 hudCol   = mix(hudSteel, srgbToLin(vec3(0.86, 0.28, 0.34)), esc * 0.65);
	em += hudCol * (headerRule * 0.36 + footerRule * 0.30 + railTicks * 0.16 + brackets * 0.42) * (0.85 + 0.35 * pulse) * displayPower;

	// ------------------------------------------------------------------------
	// 5. 0.18s Top-to-Bottom Molten-Red Refresh Wave per EXECUTION Chant
	// ------------------------------------------------------------------------
	if (sinceChant >= 0.0 && sinceChant <= 0.26) {
		float wavePos = sinceChant / 0.18;
		float distToWave = uv.y - wavePos;
		// Crisp bright leading edge + soft decaying trail above it
		float headBeam = exp(-pow(distToWave / 0.028, 2.0));
		float trail = smoothstep(-0.24, 0.0, distToWave) * step(distToWave, 0.0) * 0.38;
		float waveFade = 1.0 - smoothstep(0.16, 0.26, sinceChant);
		vec3 refreshCol = mix(srgbToLin(vec3(0.85, 0.22, 0.28)), srgbToLin(vec3(1.0, 0.36, 0.32)), headBeam);
		em += refreshCol * (headBeam * 0.92 + trail * 0.48) * waveFade * recessShadow * displayPower;
	}

	// ------------------------------------------------------------------------
	// 6. 12-Cell Beat-Lit Industrial Segment-Code Bar (Bottom Recessed Bay)
	//    1-6: Cool Steel Cyan #2d7f9d | 7-9: Deep Amber #d97a2b | 10-12: Molten Crimson #c92232
	//    Inactive: Smoked Charcoal Glass #161c24
	// ------------------------------------------------------------------------
	bool inBayHousing = (uv.x >= 0.044 && uv.x <= 0.956 && uv.y >= 0.772 && uv.y <= 0.924);
	float slotRoughMod = 0.0;
	if (inBayHousing) {
		// Dark recessed steel housing frame around the 12-slot bay
		vec3 bayMetal = srgbToLin(vec3(0.048, 0.060, 0.080));
		glassAlbedo = mix(glassAlbedo, bayMetal, 0.85);
		em *= 0.25;
		slotRoughMod = 0.22;

		if (uv.x >= 0.054 && uv.x <= 0.946 && uv.y >= 0.786 && uv.y <= 0.910) {
			float barU = (uv.x - 0.054) / (0.946 - 0.054);
			float barV = (uv.y - 0.786) / (0.910 - 0.786);
			float fIdx = clamp(floor(barU * 12.0), 0.0, 11.0);
			int slotIdx = int(fIdx);
			vec2 cellUv = vec2(fract(barU * 12.0), barV);

			// Physical dark separator mullions between each of the 12 slots
			float innerX = smoothstep(0.09, 0.13 + aaU * 12.0, cellUv.x) * (1.0 - smoothstep(0.87 - aaU * 12.0, 0.91, cellUv.x));
			float innerY = smoothstep(0.11, 0.16 + aaV * 8.0, cellUv.y) * (1.0 - smoothstep(0.84 - aaV * 8.0, 0.89, cellUv.y));
			float aperture = innerX * innerY;

			// Recessed glass rim inside each physical slot
			float cellRim = clamp(
				(smoothstep(0.06, 0.10, cellUv.x) * (1.0 - smoothstep(0.90, 0.94, cellUv.x))
				* smoothstep(0.08, 0.12, cellUv.y) * (1.0 - smoothstep(0.88, 0.92, cellUv.y))) - aperture,
				0.0, 1.0
			);

			vec3 inactiveGlass = srgbToLin(vec3(0.086, 0.110, 0.141)); // #161c24
			vec3 slotCyan      = srgbToLin(vec3(0.176, 0.498, 0.616)); // #2d7f9d (Slots 1-6)
			vec3 slotAmber     = srgbToLin(vec3(0.851, 0.478, 0.169)); // #d97a2b (Slots 7-9)
			vec3 slotCrimson   = srgbToLin(vec3(0.788, 0.133, 0.196)); // #c92232 (Slots 10-12)

			vec3 activeSlotCol = (slotIdx < 6) ? slotCyan : ((slotIdx < 9) ? slotAmber : slotCrimson);
			bool isLit = slotIdx < activeCount;

			if (isLit) {
				float dtSlot = max(0.0, u_song_time - CHANT_TIMES[slotIdx]);
				float snapOn = (u_active_segments >= 0) ? 1.0 : smoothstep(0.0, 0.055, dtSlot);
				float igniteFlare = (u_active_segments >= 0) ? (0.25 * pulse) : exp(-dtSlot * 7.5);
				// Subtle vertical filament core gradient inside each glass tube
				float coreGrad = 0.78 + 0.30 * (1.0 - abs(cellUv.y - 0.5) * 1.6);
				float subScan = 0.90 + 0.10 * sin(cellUv.y * 8.0 * 6.2831853);
				vec3 litAlbedo = mix(inactiveGlass, activeSlotCol * 0.55, snapOn);
				glassAlbedo = mix(glassAlbedo, litAlbedo, aperture);
				em += activeSlotCol * aperture * snapOn * coreGrad * subScan * (1.15 + 0.85 * igniteFlare + 0.22 * pulse) * u_intensity;
				em += activeSlotCol * cellRim * 0.32 * snapOn * u_intensity;
				slotRoughMod = mix(slotRoughMod, -0.02, aperture);
			} else {
				glassAlbedo = mix(glassAlbedo, inactiveGlass, aperture);
				// Subtle dim glass edge so inactive slots remain physically legible
				em += inactiveGlass * (aperture * 0.42 + cellRim * 0.55) * u_intensity;
				slotRoughMod = mix(slotRoughMod, 0.04, aperture);
			}
		}
	}

	// ------------------------------------------------------------------------
	// 7. Tempered Smoked Glass Edge Fresnel & Diagonal Specular Glint
	// ------------------------------------------------------------------------
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.0);
	vec3 fresnelSteel = mix(srgbToLin(vec3(0.32, 0.48, 0.65)), srgbToLin(vec3(0.58, 0.24, 0.29)), esc * 0.60);
	float diagGlint = exp(-pow((uv.x * 0.65 + uv.y * 0.35 - 0.36 - u_monolith_id * 0.05) / 0.14, 2.0)) * 0.08 * recessShadow;

	em += fresnelSteel * (fresnel * (0.34 + 0.14 * pulse) + diagGlint) * mix(0.65, 1.0, displayPower);

	ALBEDO = glassAlbedo;
	EMISSION = em;
	ROUGHNESS = clamp(0.14 + slotRoughMod + (1.0 - recessShadow) * 0.08, 0.10, 0.42);
	METALLIC = 0.15;
	SPECULAR = 0.68;
}
