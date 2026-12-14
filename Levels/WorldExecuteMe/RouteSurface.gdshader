shader_type spatial;
render_mode cull_disabled;

// ============================================================================
// RouteSurface.gdshader — World.Execute(Me) v27 Hero Road Performance Shader
// Strict 0 texture samples (pure analytical ALU), Godot 4.7 Forward Mobile.
// 100% deterministic pure function of u_song_time + vertex UV/UV2 + uniforms.
//
// Vertex / Mesh Contract:
//   UV.x  : [-1.0, +1.0] core traversable corridor; abs(UV.x) > 1.0 = outer overhang wing
//   UV.y  : routeTime in seconds [0.0 .. duration]
//   UV2.x : segMode (0.0=RegularRibbon, 1.0=AsymmetricSlabs,
//                    2.0=EXEC x12 Stage 1, 2.5=EXEC x12 Stage 2, 2.9=EXEC x12 Stage 3,
//                    3.0=jump pad, 4.0=intro static runway/rail,
//                    5.0=Ch.07A Void Bridge fragments, 6.0=FlushObstaclePlaza decal)
//   UV2.y : blockHash in [0.0, 1.0] deterministic per-block seed
//   COLOR : sRGB multiplicative shading tint (top/cornice/skirt/underside)
// ============================================================================

uniform highp float u_song_time = 0.0;
uniform float u_beat_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float u_half_bar_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float u_vocal_env : hint_range(0.0, 1.0) = 0.0;

uniform vec3 u_floor_color : source_color = vec3(0.133, 0.173, 0.212);
uniform vec3 u_accent_color : source_color = vec3(0.271, 0.878, 0.824);
uniform vec3 u_ink_color : source_color = vec3(0.929, 0.961, 0.957);

// Optional explicit drivers (< 0.0 means auto-derived deterministically from u_song_time)
uniform float u_power_wave_t = -1.0;
uniform float u_protect_frame = -1.0;
uniform float u_fill_progress_t = -1.0;
uniform float u_erase_active = -1.0;
uniform float u_narrow_weight : hint_range(0.0, 1.0) = 0.0;

// Per-block instance parameters (set via MeshInstance3D.set_instance_shader_parameter)
instance uniform float u_block_erase : hint_range(0.0, 1.0) = 0.0;
instance uniform float u_erase_time = 0.0;
instance uniform vec2 u_block_time_range = vec2(0.0, 0.0);
instance uniform float u_island_lock_t = -10.0;
instance uniform float u_wire_preview : hint_range(0.0, 1.0) = 0.0;

varying highp vec3 v_world_pos;
varying vec3 v_local_pos;
varying vec3 v_world_normal;
varying vec3 v_tint;

const float BEAT_SEC = 0.46153846;
const float HALF_BAR_SEC = 0.92307692;
const float BEAT_OFFSET = 0.213;
const float ROUTE_SPEED = 14.0;

vec3 srgbToLin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

highp float hash21(highp vec2 p) {
	highp vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Analytical hex grid distance (0 at cell border, ~0.5 at cell center)
float hexBorderDist(vec2 p) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(p, r) - h;
	vec2 b = mod(p - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float d = max(dot(abs(gv), normalize(r)), abs(gv.x));
	return 0.5 - d;
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
}

void fragment() {
	// Precompute screen-space derivatives unconditionally (avoid divergent branch derivatives)
	highp float routeT = UV.y;
	float acrossX = UV.x;
	float absX = abs(acrossX);
	float aaX = max(fwidth(acrossX), 0.004);
	float aaT = max(fwidth(routeT), 0.0025);
	float aaWorld = max(length(fwidth(v_world_pos.xz)), 0.008);

	float segMode = UV2.x;
	float blockHash = UV2.y;

	bool isTop = v_world_normal.y > 0.70;
	bool isBottom = v_world_normal.y < -0.70;
	bool isSide = !isTop && !isBottom;

	bool isAsymmetricSlab = segMode >= 0.5 && segMode < 1.5;
	bool isExecStage1 = segMode >= 1.5 && segMode < 2.25;
	bool isExecStage2 = segMode >= 2.25 && segMode < 2.70;
	bool isExecStage3 = segMode >= 2.70 && segMode < 2.96;
	bool isFloatIsland = segMode >= 1.5 && segMode < 2.96;
	bool isJumpPad = segMode >= 2.96 && segMode < 3.5;
	bool isIntroStatic = (segMode >= 3.5 && segMode < 4.5) || (((v_world_pos.x - 2.0) + v_world_pos.z) < -1.85);
	bool isVoidFragment = segMode >= 4.5 && segMode < 5.5;
	bool isFlushDecal = segMode >= 5.5;
	bool isWingCapable = isAsymmetricSlab || isExecStage2 || isExecStage3 || isVoidFragment;

	float wingDist = max(0.0, absX - 1.0);
	float inWing = isWingCapable ? smoothstep(1.0 - aaX * 1.15, 1.0 + aaX * 1.15, absX) : 0.0;
	float inCore = 1.0 - inWing;

	float depthBelowDeck = max(0.0, -v_local_pos.y);

	// ------------------------------------------------------------------------
	// 1. Rear-Erase 8x8 Hashed Grid Discard (Ch.05B 118.20-125.60s)
	//    100% deterministic from u_block_erase or (u_song_time, u_erase_time).
	// ------------------------------------------------------------------------
	float eraseAmt = clamp(u_block_erase, 0.0, 1.0);
	if (eraseAmt < 0.001 && u_erase_time > 0.001) {
		float eraseGate = (u_erase_active < 0.0) ? 1.0 : clamp(u_erase_active, 0.0, 1.0);
		eraseAmt = smoothstep(u_erase_time + 0.12, u_erase_time + 1.05, u_song_time) * eraseGate;
	}

	float eraseEdgeGlow = 0.0;
	float eraseGridLine = 0.0;
	if (eraseAmt > 0.001) {
		if (eraseAmt >= 0.992) {
			discard;
		}
		float blockSpan = u_block_time_range.y - u_block_time_range.x;
		vec2 cellCoord;
		if (isTop || isBottom) {
			float gx = clamp((acrossX * 0.5 + 0.5) * 8.0, 0.0, 7.999);
			float gy = (blockSpan > 0.01)
				? clamp(((routeT - u_block_time_range.x) / blockSpan) * 8.0, 0.0, 7.999)
				: (routeT * 26.6667);
			cellCoord = vec2(gx, gy);
		} else {
			float gx = depthBelowDeck * 6.0;
			float gy = routeT * 24.0;
			cellCoord = vec2(gx, gy);
		}
		vec2 cellId = floor(cellCoord);
		vec2 cellFrac = fract(cellCoord);
		float seedShift = floor(blockHash * 97.0);
		float cellRand = hash21(cellId + vec2(seedShift, seedShift * 0.37));
		// Slight edge-first bias while preserving crisp 8x8 mosaic disintegration
		float edgeBias = isTop ? (1.0 - absX * 0.32) : 0.72;
		float cellThresh = clamp(mix(cellRand, edgeBias, 0.18), 0.03, 0.97);
		if (cellThresh < eraseAmt) {
			discard;
		}
		float deltaErase = cellThresh - eraseAmt;
		eraseEdgeGlow = 1.0 - smoothstep(0.0, 0.15, deltaErase);
		float subBorder = min(min(cellFrac.x, 1.0 - cellFrac.x), min(cellFrac.y, 1.0 - cellFrac.y));
		eraseGridLine = (1.0 - smoothstep(0.03, 0.11, subBorder)) * smoothstep(0.0, 0.18, eraseAmt);
	}

	// Precompute block longitudinal bounds & beat grid unconditionally (shared by wireframe preview & top deck)
	float blockSpan = u_block_time_range.y - u_block_time_range.x;
	float hasBounds = step(0.01, blockSpan);
	float capDistM = (hasBounds > 0.5)
		? min(max(routeT - u_block_time_range.x, 0.0), max(u_block_time_range.y - routeT, 0.0)) * ROUTE_SPEED
		: 99.0;
	float beatCoord = (routeT - BEAT_OFFSET) / BEAT_SEC;
	float beatFrac = fract(beatCoord);
	float beatLine = 1.0 - smoothstep(0.0, 0.045 + aaT * 2.2, min(beatFrac, 1.0 - beatFrac));

	// ------------------------------------------------------------------------
	// 1B. Two-Stage Wireframe Preview -> Beat-Locked Solid (wave_rise & void_reveal)
	//     Stage 1 (u_wire_preview > 0.5): crisp hollow wireframe silhouette at final flat deckY
	//     Stage 2 (0.001..0.5): rapid edge-inward solid compilation sweep locking >= 0.92s ahead
	// ------------------------------------------------------------------------
	float wirePreview = clamp(u_wire_preview, 0.0, 1.0);
	float wireCrestGlow = 0.0;
	bool wireHollowOnly = false;
	float wireFrameMask = 0.0;
	vec3 wireThemeCol = (routeT < 25.0)
		? srgbToLin(vec3(0.24, 0.90, 0.96))
		: mix(srgbToLin(vec3(0.22, 0.50, 0.92)), srgbToLin(vec3(0.92, 0.16, 0.25)), smoothstep(173.0, 173.8, routeT));
	if (wirePreview > 0.001 && !isFlushDecal && !isFloatIsland && !isIntroStatic) {
		float capWire = (hasBounds > 0.5) ? (1.0 - smoothstep(0.04, 0.20, capDistM)) : 0.0;
		float frameWire = isTop
			? max(smoothstep(0.84 - aaX, 0.92, absX), max(capWire, beatLine * 0.42))
			: max(1.0 - smoothstep(0.02, 0.14, depthBelowDeck), capWire);
		if (wirePreview > 0.5) {
			if (frameWire < 0.22) {
				discard;
			}
			wireHollowOnly = true;
			wireFrameMask = frameWire;
		} else {
			float solidU = clamp(1.0 - wirePreview * 2.0, 0.0, 1.0);
			float fillThresh = (1.0 - solidU) * 0.88;
			float innerMetric = isTop ? absX : (1.0 - clamp(depthBelowDeck / 0.55, 0.0, 1.0));
			if (innerMetric < fillThresh && frameWire < 0.22) {
				discard;
			}
			wireCrestGlow = exp(-pow((innerMetric - fillThresh) / 0.10, 2.0)) * (1.0 - solidU * 0.65);
		}
	}

	// ------------------------------------------------------------------------
	// 2. Base Architectural Surface Shading & Micro-Bevel
	// ------------------------------------------------------------------------
	vec3 baseCol = u_floor_color * v_tint;
	vec3 col = baseCol;
	vec3 em = vec3(0.0);
	float rough = 0.76;
	float metal = 0.06;

	// Pre-start intro static runway / rails: clean dark metallic finish
	if (isIntroStatic) {
		float prePower = smoothstep(0.229, 1.10, u_song_time);
		float bevelIntro = isTop ? smoothstep(0.86, 0.96, absX) : 0.0;
		col = baseCol;
		em = u_accent_color * bevelIntro * (0.06 + 0.18 * prePower);
		rough = mix(0.74, 0.42, bevelIntro);
		metal = 0.08;
	} else if (isTop) {
		// Core-lane boundary markers: identical to legacy inside [-1.0, +1.0], cleanly bounded past 1.0 on cantilevered wings
		float outerCap = isWingCapable ? (1.0 - smoothstep(1.005, 1.045 + aaX, absX)) : 1.0;
		float edgeBevel = smoothstep(0.90 - aaX, 0.985, absX) * outerCap;
		float edgeHairline = smoothstep(0.945 - aaX, 0.985, absX) * outerCap;
		float coreBoundSeam = isWingCapable ? (1.0 - smoothstep(0.0, 0.030 + aaX * 1.15, abs(absX - 0.972))) : 0.0;
		float coreInnerRule = isWingCapable ? (1.0 - smoothstep(0.0, 0.018 + aaX, abs(absX - 0.895))) : 0.0;
		float subtleCenter = 1.0 - smoothstep(0.0, 0.025 + aaX, absX);
		// Elevated asymmetric slabs get a clean architectural edge bevel along the core walk-lane
		float plazaTrim = isAsymmetricSlab ? (smoothstep(0.86 - aaX, 0.96, absX) * outerCap) : 0.0;

		if (!isFlushDecal && !isFloatIsland) {
			// Subtle micro-bevel brightening for clean Vector3.UP specular catch
			col = mix(col, col * 1.14 + u_ink_color * 0.04, edgeBevel * 0.55);
			rough = mix(0.74, 0.36, edgeBevel);
		}

		// ====================================================================
		// CHAPTER-SPECIFIC HERO ROAD PERFORMANCES (Mutually Exclusive Branches)
		// ====================================================================

		if (isFlushDecal) {
			// ----------------------------------------------------------------
			// FLUSH OBSTACLE PLAZA FLOW-BAND DECALS (segMode == 6.0, +0.012m)
			// Seamless feathered edges into surrounding flush plaza floor!
			// ----------------------------------------------------------------
			float softFeather = smoothstep(1.0, 0.78, absX);
			rough = 0.80;
			metal = 0.04;

			if (routeT < 103.50) {
				// P3 Storybook Garden (74.6-84.3s): pale ivory woven-paper stepping lane (+12% brighter),
				// vintage sepia-ink dashed sewing border, and beat-lit pastel pink / mint stepping stone prints.
				float paperGrain = sin(v_world_pos.x * 13.0 + v_world_pos.z * 9.0) * sin(v_world_pos.x * 7.0 - v_world_pos.z * 17.0) * 0.016;
				vec3 ivoryPath = baseCol * (1.12 + paperGrain) + srgbToLin(vec3(0.026, 0.022, 0.013));
				vec3 sepiaInk = srgbToLin(vec3(0.35, 0.25, 0.19));
				vec3 pastelPink = srgbToLin(vec3(0.95, 0.62, 0.70));
				vec3 pastelMint = srgbToLin(vec3(0.45, 0.80, 0.72));

				col = mix(baseCol, ivoryPath, softFeather);

				// Ultra-fine vintage sepia-ink dashed sewing-stitch edge
				float stitchLine = 1.0 - smoothstep(0.008, 0.022 + aaX, abs(absX - 0.79));
				float stitchPhase = fract(routeT * 5.2);
				float stitchDash = smoothstep(0.14, 0.21, stitchPhase) * (1.0 - smoothstep(0.68, 0.75, stitchPhase));
				float outerHem = 1.0 - smoothstep(0.006, 0.016 + aaX, abs(absX - 0.855));
				col = mix(col, sepiaInk, stitchLine * stitchDash * 0.74 + outerHem * 0.20 * softFeather);

				// Beat-synced pastel pink / mint stepping-stone medallions
				float beatId = floor(beatCoord);
				float stepParity = mod(beatId, 2.0);
				vec2 stoneP = vec2(acrossX * 1.45, (beatFrac - 0.5) * 2.45);
				float stoneDist = length(stoneP);
				float stoneFill = 1.0 - smoothstep(0.45, 0.57 + aaX, stoneDist);
				float stoneRim = 1.0 - smoothstep(0.018, 0.056 + aaX, abs(stoneDist - 0.51));
				vec3 stoneTint = mix(pastelPink, pastelMint, stepParity);
				float nearStone = exp(-abs(routeT - u_song_time) * 0.85);
				float stoneWeight = (0.30 + 0.42 * nearStone + 0.32 * nearStone * u_beat_pulse) * softFeather;
				col = mix(col, mix(ivoryPath, stoneTint, 0.34), (stoneFill * 0.42 + stoneRim * 0.55) * stoneWeight);
				em += stoneTint * (stoneRim * 0.13 + stoneFill * 0.04) * nearStone * (0.40 + 0.60 * u_beat_pulse) * softFeather;
				rough = mix(0.80, 0.73, softFeather);
			} else if (routeT < 131.50) {
				// P5 Isolation Plaza (109.2-117.9s): ultra-restrained flush clinical ceramic micro-grid
				// and soft boundary tracks progressively dimming across the 6 "you have left" cues.
				vec2 isoUv = vec2((acrossX * 0.5 + 0.5) * 4.0, routeT * 3.0);
				vec2 ifrac = fract(isoUv);
				float ceramicGrid = 1.0 - smoothstep(0.012, 0.038 + aaX, min(min(ifrac.x, 1.0 - ifrac.x), min(ifrac.y, 1.0 - ifrac.y)));
				float extinguished = 0.0;
				extinguished += smoothstep(111.86, 112.02, u_song_time);
				extinguished += smoothstep(112.81, 112.97, u_song_time);
				extinguished += smoothstep(113.76, 113.92, u_song_time);
				extinguished += smoothstep(114.67, 114.83, u_song_time);
				extinguished += smoothstep(115.62, 115.78, u_song_time);
				extinguished += smoothstep(116.61, 116.77, u_song_time);
				float rimAlive = 1.0 - clamp(extinguished / 6.0, 0.0, 0.92);

				vec3 coolGrout = srgbToLin(vec3(0.56, 0.62, 0.69));
				vec3 boundAlive = srgbToLin(vec3(0.50, 0.60, 0.72));
				vec3 boundDim = srgbToLin(vec3(0.48, 0.23, 0.29));
				vec3 boundTint = mix(boundDim, boundAlive, rimAlive);
				float innerTrack = 1.0 - smoothstep(0.008, 0.025 + aaX, abs(absX - 0.78));
				float outerTrack = 1.0 - smoothstep(0.006, 0.019 + aaX, abs(absX - 0.855));

				col = mix(baseCol, baseCol * (1.0 - (1.0 - rimAlive) * 0.065), softFeather);
				col = mix(col, coolGrout, ceramicGrid * 0.22 * softFeather);
				col = mix(col, boundTint, (innerTrack * 0.42 + outerTrack * 0.22) * (0.45 + 0.55 * rimAlive));
				em += mix(srgbToLin(vec3(0.66, 0.19, 0.26)), boundAlive, rimAlive) * innerTrack * (0.04 + 0.13 * rimAlive);
				rough = mix(0.80, 0.74, ceramicGrid * 0.40 * softFeather);
			} else if (routeT < 184.90) {
				// P6 Astronomical Dial (169.7-175.1s): luminous ivory-white / ice-cyan star-orbit inlaid band
				// flanked by fine antique-brass star-chart graduation ticks, emerging from #c8d3e4 silver-blue dial.
				vec3 dialSilverBlue = srgbToLin(vec3(0.784, 0.827, 0.894)); // #c8d3e4
				vec3 starIvory      = srgbToLin(vec3(0.955, 0.968, 0.985));
				vec3 starIceCyan    = srgbToLin(vec3(0.810, 0.925, 0.975));
				vec3 starBrass      = srgbToLin(vec3(0.760, 0.595, 0.275));
				vec3 cobaltBlue     = srgbToLin(vec3(0.145, 0.388, 0.788));
				vec3 voidRed        = srgbToLin(vec3(0.902, 0.118, 0.196));

				vec3 outerMatch = mix(baseCol, dialSilverBlue, 0.45);
				float orbitWave = 0.5 + 0.5 * sin(routeT * 1.6 + absX * 2.2);
				vec3 starBandCol = mix(starIvory, starIceCyan, 0.22 + 0.18 * orbitWave);
				float arcRing = 1.0 - smoothstep(0.010, 0.028 + aaX, abs(fract(absX * 2.5 + sin(routeT * 0.9) * 0.12) - 0.5));
				starBandCol = mix(starBandCol, dialSilverBlue, arcRing * 0.24);
				col = mix(outerMatch, starBandCol, softFeather);

				// Preserved subtle ECG pulse waveform along centerline
				float ecgPhase6 = fract((routeT - u_song_time * 1.15) * 1.35) - 0.5;
				float qrs6 = exp(-pow(ecgPhase6 / 0.032, 2.0)) * 0.52
					- exp(-pow((ecgPhase6 + 0.048) / 0.022, 2.0)) * 0.20
					- exp(-pow((ecgPhase6 - 0.052) / 0.024, 2.0)) * 0.24
					+ exp(-pow((ecgPhase6 - 0.16) / 0.055, 2.0)) * 0.14;
				float ecgLine6 = (1.0 - smoothstep(0.018, 0.048 + aaX, abs(acrossX - qrs6))) * softFeather;
				col = mix(col, cobaltBlue, ecgLine6 * 0.46);
				em += mix(cobaltBlue, voidRed, 0.30 * u_beat_pulse) * ecgLine6 * 0.24;

				// Fine antique-brass star-chart double rail + minor/major degree ticks on both sides
				float brassOuter = 1.0 - smoothstep(0.008, 0.024 + aaX, abs(absX - 0.87));
				float brassInner = 1.0 - smoothstep(0.006, 0.018 + aaX, abs(absX - 0.77));
				float subBeatFrac = fract(beatCoord * 4.0);
				float degMinor = (1.0 - smoothstep(0.0, 0.065 + aaT * 4.5, min(subBeatFrac, 1.0 - subBeatFrac)))
					* smoothstep(0.77 - aaX, 0.80, absX) * (1.0 - smoothstep(0.84, 0.87 + aaX, absX));
				float degMajor = beatLine * smoothstep(0.70 - aaX, 0.74, absX) * (1.0 - smoothstep(0.88, 0.91 + aaX, absX));
				float brassMask = clamp(brassOuter * 0.85 + brassInner * 0.65 + degMinor * 0.52 + degMajor * 0.92, 0.0, 1.0);
				float n4W6 = max(u_narrow_weight, smoothstep(173.3, 173.8, routeT));
				vec3 trimCol6 = mix(starBrass, voidRed, n4W6 * 0.62);
				col = mix(col, trimCol6, brassMask * 0.88);
				em += trimCol6 * (brassOuter * (0.12 + 0.34 * n4W6) + degMajor * (0.16 + 0.22 * u_beat_pulse));
				rough = mix(0.76, 0.34, brassMask);
				metal = mix(0.06, 0.48, brassMask);
			} else {
				// Graceful fallback for any future flush plaza flow-band
				float twinA = 1.0 - smoothstep(0.008, 0.022 + aaX, abs(absX - 0.80));
				float twinB = 1.0 - smoothstep(0.006, 0.018 + aaX, abs(absX - 0.86));
				col = mix(baseCol, baseCol * 1.08, softFeather);
				em += u_accent_color * (twinA * 0.22 + twinB * 0.12);
			}
		} else if (routeT < 23.80) {
			// ----------------------------------------------------------------
			// CH.01 (0.00-23.80s): Boot Power -> PROTECTION -> Pieces -> Fill-White -> New World -> C1
			// ----------------------------------------------------------------
			vec3 graphiteDark = srgbToLin(vec3(0.090, 0.133, 0.176));   // #17222d
			vec3 cyanEnergy   = srgbToLin(vec3(0.224, 0.839, 0.894));   // #39d6e4
			vec3 goldAccent   = srgbToLin(vec3(0.960, 0.820, 0.360));   // #f5d15c

			// ① Power line boot wave (0.229-1.807s) & early corridor (routeT < 3.95s)
			if (routeT < 3.95) {
				float waveT = (u_power_wave_t >= 0.0)
					? u_power_wave_t
					: mix(-0.15, 4.35, smoothstep(0.229, 1.807, u_song_time));
				float energized = (1.0 - smoothstep(waveT - 0.12, waveT + 0.18, routeT)) * smoothstep(0.20, 0.28, u_song_time);
				float waveFront = exp(-pow((routeT - waveT) / 0.16, 2.0)) * smoothstep(0.20, 0.30, u_song_time) * (1.0 - smoothstep(1.85, 2.35, u_song_time));

				col = mix(graphiteDark * 0.72, graphiteDark * 1.12, energized);
				// Center energy bus + side capacitor ticks
				float centerBus = (1.0 - smoothstep(0.015, 0.045 + aaX, absX)) * energized;
				float sideBus = (1.0 - smoothstep(0.012, 0.032 + aaX, abs(absX - 0.56))) * energized;
				float capTicks = beatLine * smoothstep(0.45, 0.65, absX) * (1.0 - smoothstep(0.80, 0.90, absX)) * energized;
				em += cyanEnergy * (centerBus * 0.42 + sideBus * 0.24 + capTicks * 0.52 + waveFront * 1.45);
				col = mix(col, col + cyanEnergy * 0.16, waveFront);

				// PROTECTION glowing shield border + micro-hex shield pattern (1.90-3.88s)
				float autoProt = smoothstep(1.88, 2.35, u_song_time) * (1.0 - smoothstep(3.95, 4.45, u_song_time));
				float protEnv = (u_protect_frame >= 0.0) ? clamp(u_protect_frame, 0.0, 1.0) : autoProt;
				float protSegMask = smoothstep(1.55, 1.92, routeT) * (1.0 - smoothstep(3.80, 3.95, routeT));
				float protW = protEnv * protSegMask;
				if (protW > 0.001) {
					// Lock flash right at 3.213s "PROTECTION"
					float lockSnap = smoothstep(3.16, 3.24, u_song_time);
					float lockFlash = exp(-pow((u_song_time - 3.26) / 0.16, 2.0));
					float shieldBand = smoothstep(0.78 - aaX, 0.86, absX);
					float shieldCore = smoothstep(0.88 - aaX, 0.94, absX);
					float hexD = hexBorderDist(vec2(acrossX * 4.5, routeT * 11.0));
					float hexLines = (1.0 - smoothstep(0.02, 0.09, hexD)) * smoothstep(0.48, 0.84, absX);
					vec3 shieldCol = mix(cyanEnergy, mix(cyanEnergy, goldAccent, 0.48), lockSnap);
					col = mix(col, shieldCol * 0.45, shieldBand * protW * 0.6);
					em += shieldCol * (shieldBand * 0.48 + shieldCore * 0.85 + hexLines * 0.30) * protW * (1.0 + lockFlash * 0.95);
					rough = mix(rough, 0.30, shieldBand * protW);
				}
			}
			// ② Lay down your pieces — high-contrast 130 BPM beat checkerboard (3.93-7.56s)
			else if (routeT < 7.52) {
				float blendIn = smoothstep(3.93, 4.10, routeT);
				float blendOut = 1.0 - smoothstep(7.38, 7.52, routeT);
				float chessW = blendIn * blendOut;
				float cellU = (acrossX * 0.5 + 0.5) * 4.0;
				float cellV = beatCoord;
				vec2 cId = floor(vec2(cellU, cellV));
				vec2 cFr = fract(vec2(cellU, cellV));
				float parity = mod(cId.x + cId.y, 2.0);
				vec3 darkSq  = srgbToLin(vec3(0.075, 0.118, 0.180)); // #131e2e
				vec3 lightSq = srgbToLin(vec3(0.165, 0.235, 0.315)); // #2a3c50 (calm vs cream line >= 6:1)
				vec3 chessCol = mix(darkSq, lightSq, parity);
				float grout = 1.0 - smoothstep(0.025, 0.065 + aaX * 1.5, min(min(cFr.x, 1.0 - cFr.x), min(cFr.y, 1.0 - cFr.y)));
				chessCol = mix(chessCol, srgbToLin(vec3(0.045, 0.070, 0.105)), grout * 0.65);
				col = mix(col, chessCol, chessW);
				// Subtle beat pulse on active tiles near player + crisp outer rail
				float nearBeat = exp(-abs(routeT - u_song_time) * 1.1) * u_beat_pulse;
				em += cyanEnergy * ((grout * 0.10 + parity * 0.05) * nearBeat + edgeHairline * 0.34) * chessW;
				rough = mix(0.68, 0.44, parity * chessW);
			}
			// ③ Fill in my data parameters / INITIALIZATION — Progress Bar Fill-White (7.52-11.26s)
			else if (routeT < 11.26) {
				vec3 darkFill  = srgbToLin(vec3(0.094, 0.137, 0.180)); // #18232e
				vec3 whiteFill = srgbToLin(vec3(0.867, 0.902, 0.933)); // #dde6ee (porcelain white, >10:1 vs black line)
				vec3 scanCyan  = srgbToLin(vec3(0.55, 0.95, 1.0));

				float fillProg = clamp((u_song_time - 7.56) / 2.64, 0.0, 1.0);
				// Progress front leads player by +0.2..+0.6s so black inverted line ALWAYS rides on porcelain white
				// while the luminous cyan-white scanning frontier stays clearly visible right ahead in viewport.
				float autoFillT = (u_song_time < 7.45)
					? 7.40
					: mix(7.72, 11.30, fillProg * 0.72 + fillProg * fillProg * 0.28);
				float fillFrontT = (u_fill_progress_t >= 0.0) ? u_fill_progress_t : autoFillT;

				float filledMask = smoothstep(fillFrontT + 0.025, fillFrontT - 0.045, routeT);
				// 0.45m (0.032s) glowing cyan-white scan band right at the frontier
				float frontBand = exp(-pow((routeT - fillFrontT) / 0.038, 2.0)) * smoothstep(7.48, 7.62, u_song_time) * (1.0 - smoothstep(10.15, 10.45, u_song_time));

				// Dot-matrix buffer cells ahead of the fill frontier
				vec2 dotUv = fract(vec2((acrossX * 0.5 + 0.5) * 6.0, routeT * 10.0)) - 0.5;
				float dotCell = (1.0 - smoothstep(0.14, 0.24, length(dotUv))) * (1.0 - filledMask);

				// Subtle precision rule lines on the porcelain white filled surface
				float whiteGrid = max(beatLine * 0.35, (1.0 - smoothstep(0.0, 0.03 + aaX, abs(absX - 0.84))) * 0.65);
				vec3 filledSurface = mix(whiteFill, srgbToLin(vec3(0.72, 0.79, 0.85)), whiteGrid * 0.35);

				// 10.20-11.16s INITIALIZATION full-width calibration pulse
				float initPulseT = mix(7.55, 11.35, smoothstep(10.20, 11.12, u_song_time));
				float initPulse = exp(-pow((routeT - initPulseT) / 0.14, 2.0)) * smoothstep(10.16, 10.24, u_song_time) * (1.0 - smoothstep(11.10, 11.24, u_song_time));

				col = mix(darkFill, filledSurface, filledMask);
				em += cyanEnergy * dotCell * 0.22;
				em += scanCyan * frontBand * 1.55;
				em += mix(srgbToLin(vec3(0.18, 0.24, 0.30)), scanCyan, 0.75) * initPulse * 0.65;
				// Clean cyan outer rail framing the white progress bar
				em += cyanEnergy * edgeHairline * (0.22 + 0.32 * filledMask);
				rough = mix(0.72, 0.42, filledMask);
			}
			// ④ Set up our new world / SIMULATION — Wave Rise Stitched Seams (11.26-15.22s)
			else if (routeT < 15.22) {
				vec3 panelCol = mix(baseCol, srgbToLin(vec3(0.105, 0.165, 0.225)), 0.45);
				// Stitched glowing seams at block ends (or half-beat cadence fallback)
				float seamBand = (hasBounds > 0.5)
					? (1.0 - smoothstep(0.0, 0.16, capDistM))
					: (1.0 - smoothstep(0.0, 0.04 + aaT * 2.0, min(fract(routeT / HALF_BAR_SEC), 1.0 - fract(routeT / HALF_BAR_SEC))));
				float subGridX = 1.0 - smoothstep(0.0, 0.025 + aaX, abs(fract((acrossX + 1.0) * 2.0) - 0.5));
				float simLock = exp(-pow((u_song_time - 14.08) / 0.28, 2.0));
				col = panelCol;
				em += mix(cyanEnergy, goldAccent, 0.35 + 0.45 * simLock) * (seamBand * (0.68 + 0.35 * u_beat_pulse) + edgeHairline * 0.36);
				em += cyanEnergy * subGridX * 0.08 * (1.0 + simLock * 1.4);
				rough = mix(0.68, 0.34, max(seamBand, edgeBevel));
			}
			// ⑤ C1 High-speed stable circuit corridor (15.22-23.80s)
			else {
				float sideRail = 1.0 - smoothstep(0.014, 0.034 + aaX, abs(absX - 0.78));
				float flowDash = smoothstep(0.45, 0.65, fract(routeT * 1.8 - u_song_time * 1.2));
				float centerDash = subtleCenter * flowDash;
				em += u_accent_color * (sideRail * (0.34 + 0.18 * u_half_bar_pulse) + centerDash * 0.22 + edgeHairline * 0.22);
			}
		} else if (routeT < 44.52) {
			// ----------------------------------------------------------------
			// CH.02 (23.80-44.52s): Point -> Circle -> Sine/Tangent -> Dimensions / N1 Narrow
			// ----------------------------------------------------------------
			vec3 blueprintCyan = srgbToLin(vec3(0.368, 0.768, 0.910)); // #5ec4e8
			vec3 alarmRed      = srgbToLin(vec3(0.980, 0.180, 0.280)); // #fa2e47

			if (routeT < 29.20) {
				// Point coordinate dot-matrix + axis crosshairs
				vec2 gridP = vec2((acrossX * 0.5 + 0.5) * 4.0, beatCoord);
				vec2 gf = fract(gridP) - 0.5;
				float dotM = 1.0 - smoothstep(0.06, 0.13, length(gf));
				float crossH = (1.0 - smoothstep(0.015, 0.04, abs(gf.x))) * step(abs(gf.y), 0.18);
				float crossV = (1.0 - smoothstep(0.015, 0.04, abs(gf.y))) * step(abs(gf.x), 0.18);
				em += blueprintCyan * (dotM * 0.26 + max(crossH, crossV) * 0.18 + edgeHairline * 0.24) * (0.85 + 0.25 * u_beat_pulse);
			} else if (routeT < 33.00) {
				// Concentric polar rings & degree ticks (core lane)
				float rPolar = length(vec2(acrossX * 1.6, (fract(routeT * 0.45) - 0.5) * 3.2));
				float ringM = 1.0 - smoothstep(0.03, 0.08 + aaWorld * 0.4, abs(fract(rPolar * 2.4) - 0.5));
				float degTick = beatLine * smoothstep(0.68, 0.88, absX) * outerCap;
				em += blueprintCyan * (ringM * 0.22 * inCore + degTick * 0.34 + edgeHairline * 0.28);
			} else if (routeT < 37.50) {
				// Dual-phase flowing sine ribbons + diagonal tangent hatch along edges (core lane)
				float s1 = sin(routeT * 5.8 - u_song_time * 2.6) * 0.48;
				float s2 = sin(routeT * 5.8 - u_song_time * 2.6 + 3.14159) * 0.48;
				float wave1 = (1.0 - smoothstep(0.025, 0.065 + aaX, abs(acrossX - s1))) * inCore;
				float wave2 = (1.0 - smoothstep(0.025, 0.065 + aaX, abs(acrossX - s2))) * inCore;
				float diagHatch = (1.0 - smoothstep(0.04, 0.11, abs(fract(acrossX * 3.0 + routeT * 2.2) - 0.5))) * smoothstep(0.64, 0.86, absX) * outerCap;
				em += blueprintCyan * (wave1 * 0.42 + wave2 * 0.28 + diagHatch * 0.20 + edgeHairline * 0.26);
			} else {
				// 3D dimensional facet crease + N1 Limitations crimson alarm border (40.8-44.5s)
				float facetFold = (1.0 - smoothstep(0.015, 0.045 + aaX, abs(absX - 0.42))) * 0.20 * inCore;
				float n1W = max(u_narrow_weight, smoothstep(40.75, 41.35, routeT) * (1.0 - smoothstep(44.10, 44.50, routeT)));
				float warnStripe = step(0.5, fract(routeT * 4.0 - u_song_time * 2.0)) * smoothstep(0.76 - aaX, 0.88, absX) * outerCap;
				em += mix(blueprintCyan, alarmRed, n1W * 0.85) * (facetFold + edgeBevel * (0.28 + 0.55 * n1W));
				em += alarmRed * warnStripe * n1W * (0.55 + 0.45 * u_beat_pulse);
			}

			// P2 Blueprint Drafting Board (29.2-40.8s, AsymmetricSlabs):
			// Crisp drafting core-lane boundary + cantilevered engineering blueprint margin (absX > 1.0)
			if (isAsymmetricSlab && routeT >= 29.0 && routeT <= 40.95) {
				vec3 paleCyanInk = srgbToLin(vec3(0.52, 0.86, 0.96));
				em += blueprintCyan * (coreBoundSeam * 0.54 + coreInnerRule * 0.22);
				col = mix(col, col + paleCyanInk * 0.08, coreBoundSeam * 0.65);
				if (inWing > 0.001) {
					vec3 wingBase = baseCol * 0.86;
					float stepShadow = exp(-wingDist * 14.0);
					wingBase = mix(wingBase, wingBase * 0.74, stepShadow * 0.55);

					// Equidistant millimeter / half-beat / major-beat drafting ruler graduations
					float qFrac = fract(beatCoord * 4.0);
					float hFrac = fract(beatCoord * 2.0);
					float tickMinor = (1.0 - smoothstep(0.0, 0.075 + aaT * 4.5, min(qFrac, 1.0 - qFrac))) * (1.0 - smoothstep(0.16, 0.22 + aaX, wingDist));
					float tickMid   = (1.0 - smoothstep(0.0, 0.060 + aaT * 3.2, min(hFrac, 1.0 - hFrac))) * (1.0 - smoothstep(0.32, 0.40 + aaX, wingDist));
					float tickMajor = beatLine * (1.0 - smoothstep(0.54, 0.64 + aaX, wingDist));
					float rulerTicks = max(tickMajor, max(tickMid * 0.78, tickMinor * 0.55));

					// 45-degree drafting diagonal hatch + subtle coordinate sub-grid
					float hatchSign = (acrossX >= 0.0) ? 1.0 : -1.0;
					float hatchCoord = fract(wingDist * 3.1 + routeT * 2.75 * hatchSign);
					float diag45 = (1.0 - smoothstep(0.025, 0.075 + aaX * 1.4, abs(hatchCoord - 0.5))) * smoothstep(0.05, 0.14, wingDist);
					float wingGridX = 1.0 - smoothstep(0.014, 0.038 + aaX, abs(fract(wingDist * 1.25) - 0.5));

					vec3 wingCol = mix(wingBase, mix(wingBase, paleCyanInk, 0.30), diag45 * 0.36 + wingGridX * 0.24 + rulerTicks * 0.60);
					vec3 wingEm = paleCyanInk * (rulerTicks * (0.34 + 0.16 * u_beat_pulse) + diag45 * 0.08 + wingGridX * 0.10);
					col = mix(col, wingCol, inWing);
					em = mix(em, wingEm, inWing) + blueprintCyan * coreBoundSeam * 0.45;
					rough = mix(rough, mix(0.76, 0.46, rulerTicks), inWing);
				}
			}
		} else if (routeT < 74.39) {
			// ----------------------------------------------------------------
			// CH.03 (44.52-74.39s): 🔒 Zone A Protected (44.52-55.60s) -> Unite -> Fast-Forward
			// ----------------------------------------------------------------
			vec3 acCyan   = srgbToLin(vec3(0.32, 0.84, 0.92));
			vec3 dcGold   = srgbToLin(vec3(0.95, 0.76, 0.34));

			if (routeT < 49.00) {
				// 🔒 Zone A (AC/DC): ultra-clean non-intrusive dual outer margin rail only
				float acDcSwap = smoothstep(-0.2, 0.2, sin(routeT * 3.6 - u_song_time * 3.2));
				float rail = 1.0 - smoothstep(0.015, 0.038 + aaX, abs(absX - 0.82));
				em += mix(acCyan, dcGold, acDcSwap) * rail * 0.26;
			} else if (routeT < 51.05) {
				// 🔒 Zone A (blind my vision / dizzy): keep deck pure and distraction-free
				em += u_accent_color * edgeHairline * 0.14;
			} else if (routeT < 57.35) {
				// 🔒 Zone A exit + A.D./B.C. backward timeline ticks on outer margins
				float revTick = 1.0 - smoothstep(0.0, 0.06 + aaT * 2.4, abs(fract(routeT * 2.4 + u_song_time * 0.85) - 0.5));
				float majorTick = 1.0 - smoothstep(0.0, 0.05 + aaT * 2.0, abs(fract(routeT * 0.6 + u_song_time * 0.2125) - 0.5));
				float outerBand = smoothstep(0.74, 0.92, absX);
				float innerBand = smoothstep(0.58, 0.92, absX);
				em += dcGold * (revTick * outerBand * 0.22 + majorTick * innerBand * 0.26 + edgeHairline * 0.18);
			} else if (routeT < 62.00) {
				// Unite (58.5-62.0s): dual cyan/gold light tracks merging to center seam
				float mergeU = smoothstep(58.4, 61.6, routeT);
				float trackOff = mix(0.68, 0.05, mergeU);
				float leftTrack  = 1.0 - smoothstep(0.02, 0.055 + aaX, abs(acrossX + trackOff));
				float rightTrack = 1.0 - smoothstep(0.02, 0.055 + aaX, abs(acrossX - trackOff));
				em += acCyan * leftTrack * 0.45 + dcGold * rightTrack * 0.45 + dcGold * edgeHairline * 0.20;
			} else {
				// Fast-forward / STIMULATIONS (62.0-74.39s): "Clean Road, Dense World"
				// Keep core walk lane absX < 0.72 pure deep indigo so gold player line stays >= 7:1 contrast;
				// confine crisp micro-circuit pulse chevrons strictly to outer margins [0.74..0.96].
				float marginBand = smoothstep(0.73 - aaX, 0.78, absX) * (1.0 - smoothstep(0.93, 0.985, absX));
				float marginPulse = 1.0 - smoothstep(0.05, 0.14, abs(fract(routeT * 2.167 - u_song_time * 2.6 - absX * 0.45) - 0.5));
				vec3 stimTint = mix(acCyan, dcGold, smoothstep(64.5, 67.5, routeT));
				em += stimTint * (marginBand * marginPulse * (0.34 + 0.24 * u_beat_pulse) + edgeHairline * 0.28);
			}
		} else if (routeT < 103.50) {
			// ----------------------------------------------------------------
			// CH.04 (74.39-103.50s): Warm Paper Garden -> Gender/AM-PM Sundial
			// Keep bright paper luminance clean so dark ink line (#1c2028) stays >= 7:1!
			// ----------------------------------------------------------------
			if (routeT < 88.65) {
				vec2 tileUv = vec2((acrossX * 0.5 + 0.5) * 3.0, beatCoord);
				vec2 tf = fract(tileUv);
				float grout = 1.0 - smoothstep(0.015, 0.045 + aaX, min(min(tf.x, 1.0 - tf.x), min(tf.y, 1.0 - tf.y)));
				// Organic watercolor tint per phrase: eggplant -> tomato -> warm amber
				vec3 inkEggplant = srgbToLin(vec3(0.50, 0.25, 0.58));
				vec3 inkTomato   = srgbToLin(vec3(0.80, 0.25, 0.28));
				vec3 inkAmber    = srgbToLin(vec3(0.76, 0.56, 0.24));
				vec3 phraseTint = mix(inkEggplant, inkTomato, smoothstep(77.4, 78.2, routeT));
				phraseTint = mix(phraseTint, inkAmber, smoothstep(81.1, 81.9, routeT));
				float edgeWash = smoothstep(0.55, 0.95, absX) * (0.28 + 0.14 * u_beat_pulse);
				col = mix(col, mix(col, phraseTint, 0.36), grout * 0.60 + edgeWash * 0.42);
				// Crisp darker-paper architectural bevel border for elevated plaza walkway clarity
				col = mix(col, col * 0.76, plazaTrim * 0.45);
			} else {
				// Gender crimson/cobalt dual rails + AM->PM diagonal warmth sweep (94.1-95.6s)
				vec3 femRed   = srgbToLin(vec3(0.82, 0.20, 0.28));
				vec3 mascBlue = srgbToLin(vec3(0.18, 0.42, 0.72));
				vec3 sideTint = mix(femRed, mascBlue, smoothstep(-0.08, 0.08, acrossX));
				float marginRail = smoothstep(0.78 - aaX, 0.90, absX) * outerCap;
				float tickM = beatLine * smoothstep(0.68, 0.88, absX) * outerCap;
				// AM->PM diagonal solar temperature shift
				float pmSweep = smoothstep(94.0, 95.8, u_song_time);
				float diagGrad = clamp(0.5 + clamp(acrossX, -1.5, 1.5) * 0.28 + (pmSweep - 0.5) * 1.4, 0.0, 1.0);
				float amPmEnv = smoothstep(93.4, 94.1, routeT) * (1.0 - smoothstep(96.0, 97.2, routeT));
				vec3 sunWarm = srgbToLin(vec3(0.95, 0.88, 0.74));
				vec3 duskCool = srgbToLin(vec3(0.72, 0.80, 0.92));
				col = mix(col, mix(sunWarm, duskCool, diagGrad), amPmEnv * 0.32);
				col = mix(col, sideTint, (marginRail * 0.42 + tickM * 0.30));
				em += sideTint * marginRail * 0.14;

				// P4 Sundial Fan Stone (88.7-99.2s, AsymmetricSlabs):
				// Bronze meridian core boundary + carved pale limestone fan wing with radial bronze dial grooves
				if (isAsymmetricSlab && routeT >= 88.5 && routeT <= 99.5) {
					vec3 bronzeGroove = srgbToLin(vec3(0.58, 0.42, 0.20));
					vec3 warmStone = srgbToLin(vec3(0.87, 0.82, 0.73));
					col = mix(col, bronzeGroove, coreBoundSeam * 0.68 + coreInnerRule * 0.26);
					rough = mix(rough, 0.38, coreBoundSeam);
					metal = mix(metal, 0.34, coreBoundSeam);
					if (inWing > 0.001) {
						float stoneStrat = sin(v_world_pos.x * 5.2 + v_world_pos.z * 4.6) * 0.018 + cos(v_world_pos.x * 11.0 - v_world_pos.z * 8.5) * 0.010;
						vec3 wingStone = mix(baseCol * 0.93, warmStone, 0.36) * (1.0 + stoneStrat);
						wingStone = mix(wingStone, mix(sunWarm, duskCool, diagGrad), amPmEnv * 0.28);
						// Radial bronze sundial grooves + concentric arc rings
						vec2 fanP = vec2(wingDist + 0.58, (fract(beatCoord * 0.25) - 0.5) * 2.35);
						float fanAng = atan(fanP.y, fanP.x);
						float fanRad = length(fanP);
						float radialGroove = 1.0 - smoothstep(0.025, 0.070 + aaX * 1.3, abs(fract(fanAng * 4.6) - 0.5));
						float arcGroove = 1.0 - smoothstep(0.018, 0.052 + aaX * 1.2, abs(fract(fanRad * 1.55) - 0.5));
						float stepRecess = exp(-wingDist * 12.0) * 0.22;
						float grooveMask = clamp(radialGroove * 0.85 + arcGroove * 0.62, 0.0, 1.0);
						wingStone = mix(wingStone, wingStone * 0.82, stepRecess);
						wingStone = mix(wingStone, bronzeGroove, grooveMask * 0.64);
						col = mix(col, wingStone, inWing);
						em = mix(em, bronzeGroove * grooveMask * (0.06 + 0.08 * u_beat_pulse), inWing);
						rough = mix(rough, mix(0.78, 0.40, grooveMask), inWing);
						metal = mix(metal, mix(0.05, 0.30, grooveMask), inWing);
					}
				}
			}
		} else if (routeT < 131.50) {
			// ----------------------------------------------------------------
			// CH.05 (103.50-131.50s): Vibrations -> Isolation -> Rear Erase -> Reference Error
			// ----------------------------------------------------------------
			vec3 eqCyan   = srgbToLin(vec3(0.32, 0.86, 0.92));
			vec3 errRed   = srgbToLin(vec3(0.910, 0.157, 0.231)); // #e8283b

			if (routeT < 109.20) {
				// Real-time vocal equalizer bars along road margins driven by u_vocal_env
				float barId = floor(routeT * 9.0);
				float barH = hash21(vec2(barId, 13.7));
				float level = clamp(0.12 + (0.28 + 0.65 * u_vocal_env) * (0.45 + 0.55 * sin(barH * 6.283 + u_song_time * 9.0)), 0.0, 0.95);
				float barMask = smoothstep(1.0 - level * 0.32 - aaX, 1.0 - level * 0.32 + aaX, absX);
				float barGap = step(0.18, fract(routeT * 9.0));
				em += eqCyan * (barMask * barGap * (0.48 + 0.35 * u_vocal_env) + edgeHairline * 0.26);
			} else if (routeT < 118.20) {
				// Clinical isolation ceramic grid; outer rim dims step-by-step across 6 "you have left" cues
				vec2 isoUv = vec2((acrossX * 0.5 + 0.5) * 4.0, routeT * 3.0);
				vec2 ifrac = fract(isoUv);
				float grout = 1.0 - smoothstep(0.015, 0.045 + aaX, min(min(ifrac.x, 1.0 - ifrac.x), min(ifrac.y, 1.0 - ifrac.y)));
				float extinguished = 0.0;
				extinguished += smoothstep(111.86, 112.02, u_song_time);
				extinguished += smoothstep(112.81, 112.97, u_song_time);
				extinguished += smoothstep(113.76, 113.92, u_song_time);
				extinguished += smoothstep(114.67, 114.83, u_song_time);
				extinguished += smoothstep(115.62, 115.78, u_song_time);
				extinguished += smoothstep(116.61, 116.77, u_song_time);
				float rimAlive = 1.0 - clamp(extinguished / 6.0, 0.0, 0.92);
				col = mix(col, col * 0.80, grout * 0.55);
				col = mix(col, col * 0.88, (1.0 - rimAlive) * 0.35);
				em += mix(srgbToLin(vec3(0.45, 0.58, 0.72)), errRed, 1.0 - rimAlive) * edgeHairline * (0.14 + 0.30 * rimAlive);
			} else if (routeT < 125.60) {
				// Rear-erase clinical grid (118.20-125.60s)
				vec2 erUv = vec2((acrossX * 0.5 + 0.5) * 4.0, routeT * 3.5);
				vec2 efrac = fract(erUv);
				float grout = 1.0 - smoothstep(0.018, 0.05 + aaX, min(min(efrac.x, 1.0 - efrac.x), min(efrac.y, 1.0 - efrac.y)));
				col = mix(col, col * 0.78, grout * 0.50);
				// Subtle dark crimson narrow-corridor N2 rim
				em += errRed * edgeHairline * (0.28 + 0.22 * u_beat_pulse);
			} else {
				// Reference error / Access denied hazard stripes & micro glitch scan
				float diag = step(0.5, fract(routeT * 5.0 + acrossX * 2.5));
				float marginHazard = smoothstep(0.76 - aaX, 0.86, absX) * diag;
				float glitchRow = step(0.92, hash21(vec2(floor(routeT * 18.0), floor(u_song_time * 16.0))));
				col = mix(col, srgbToLin(vec3(0.10, 0.11, 0.14)), marginHazard * 0.65);
				em += errRed * (marginHazard * 0.45 + glitchRow * smoothstep(0.55, 0.95, absX) * 0.55 + edgeHairline * 0.30);
			}
		} else if (routeT < 162.72) {
			// ----------------------------------------------------------------
			// CH.06 (131.50-162.72s): Processor -> EXECUTION x12 360deg Islands -> 🔒 Zone B
			// ----------------------------------------------------------------
			vec3 coolRed   = srgbToLin(vec3(1.00, 0.15, 0.25)); // #ff2640
			vec3 coolWhite = srgbToLin(vec3(0.92, 0.96, 1.00)); // #ebf5ff

			if (routeT < 147.75 && !isFloatIsland) {
				// Ch.06A dark charcoal high-voltage rail + rhythmic transverse crimson scan
				float rail = 1.0 - smoothstep(0.014, 0.034 + aaX, abs(absX - 0.74));
				float scanSweep = exp(-pow(fract(routeT * 0.55 - u_song_time * 0.85) - 0.5, 2.0) * 60.0);
				em += coolRed * (rail * 0.34 + scanSweep * 0.46 + edgeHairline * 0.28);
			} else if (isFloatIsland || routeT < 158.98) {
				// EXECUTION x12 unified dark obsidian island surface (zero per-segment sub-rectangle borders;
				// single whole-island outer perimeter frame is rendered by ExecIslandBorder_00..11).
				vec3 islandCore = srgbToLin(vec3(0.13, 0.083, 0.15));
				col = mix(baseCol, islandCore, 0.82);
				float lockAge = u_song_time - u_island_lock_t;
				float lockFlash = (u_island_lock_t > 0.0 && lockAge >= -0.04 && lockAge <= 0.42)
					? exp(-max(0.0, lockAge) * 9.5) * smoothstep(-0.04, 0.02, lockAge)
					: 0.0;
				float execPulse = 0.72 + 0.28 * u_half_bar_pulse + 0.12 * u_beat_pulse;
				em += mix(coolRed, coolWhite, 0.35) * lockFlash * 0.28 * execPulse;
				rough = 0.52;
				metal = 0.24;
			} else {
				// 🔒 BENCHMARK ZONE B (159.01-162.72s): Pure stark red/white clarity, zero visual clutter
				em += coolRed * edgeHairline * (u_song_time < 161.75 ? 0.34 : 0.20);
			}
		} else if (routeT < 184.83) {
			// ----------------------------------------------------------------
			// CH.07 (162.72-184.83s): Pure White Void / ECG Recovery -> Purple Night Search
			// ----------------------------------------------------------------
			vec3 cobaltBlue = srgbToLin(vec3(0.145, 0.388, 0.788)); // #2563c9
			vec3 voidRed    = srgbToLin(vec3(0.902, 0.118, 0.196)); // #e61e32
			vec3 cursorCyan = srgbToLin(vec3(0.270, 0.910, 0.945)); // #45e8f1

			if (routeT < 175.85) {
				if (isVoidFragment) {
					// Ch.07A Void Bridge (162.72-169.72s, segMode == 5.0):
					// The Faded minimalist ice-blue floating stone + sharp cut crystal-facet overhang wing
					vec3 icePorcelain = srgbToLin(vec3(0.84, 0.89, 0.95));
					vec3 iceStoneWing = srgbToLin(vec3(0.70, 0.80, 0.91));
					vec3 iceShadowRim = srgbToLin(vec3(0.45, 0.57, 0.72));
					vec3 iceGlintCol  = srgbToLin(vec3(0.94, 0.98, 1.00));

					col = mix(col, icePorcelain, 0.34 * inCore);
					// Crisp glacier-steel core lane inlay seam so floating core walk-line pops immediately
					col = mix(col, iceShadowRim, coreBoundSeam * 0.62 + coreInnerRule * 0.28);
					em += mix(cobaltBlue, iceGlintCol, 0.55) * coreBoundSeam * 0.18;
					rough = mix(rough, 0.30, coreBoundSeam);
					metal = mix(metal, 0.24, coreBoundSeam);

					if (inWing > 0.001) {
						float facetA = sin(wingDist * 4.8 + routeT * 3.1 + blockHash * 6.283);
						float facetB = cos(wingDist * 3.4 - routeT * 4.5 + blockHash * 4.17);
						float crystalPlane = smoothstep(-0.16, 0.16, facetA * facetB);
						float facetCrease = 1.0 - smoothstep(0.0, 0.075 + aaX * 1.4, abs(facetA * facetB));
						float diagRefract = exp(-pow(fract(wingDist * 0.85 - routeT * 0.55 + blockHash) - 0.5, 2.0) * 28.0);
						float stepShadow = exp(-wingDist * 11.0);

						vec3 wingIce = mix(baseCol, iceStoneWing, 0.60);
						wingIce = mix(wingIce * 0.91, mix(wingIce, iceGlintCol, 0.38), crystalPlane);
						wingIce = mix(wingIce, iceShadowRim, stepShadow * 0.52 + facetCrease * 0.40);
						wingIce = mix(wingIce, iceGlintCol, diagRefract * 0.42);
						col = mix(col, wingIce, inWing);
						em = mix(em, iceGlintCol * (diagRefract * 0.22 + facetCrease * 0.08 * (0.6 + 0.4 * u_beat_pulse)), inWing);
						rough = mix(rough, mix(0.46, 0.18, crystalPlane * 0.65 + diagRefract * 0.35), inWing);
						metal = mix(metal, mix(0.10, 0.34, facetCrease * 0.6 + diagRefract * 0.4), inWing);
					}
				}

				// White void recovery ripple + ECG heartbeat scan wave (168.0-175.6s)
				float ripplePhase = fract((routeT - u_song_time) * 0.85);
				float rippleRing = (1.0 - smoothstep(0.02, 0.08, abs(ripplePhase - 0.25))) * smoothstep(166.5, 169.5, routeT) * inCore;
				col = mix(col, mix(col, cobaltBlue, 0.28), rippleRing * 0.55);

				// ECG pulse waveform traveling along centerline (168.0-175.6s)
				float ecgActive = smoothstep(168.0, 169.2, routeT) * (1.0 - smoothstep(175.2, 175.8, routeT));
				if (ecgActive > 0.001) {
					float ecgPhase = fract((routeT - u_song_time * 1.15) * 1.35) - 0.5;
					float qrs = exp(-pow(ecgPhase / 0.032, 2.0)) * 0.62
						- exp(-pow((ecgPhase + 0.048) / 0.022, 2.0)) * 0.24
						- exp(-pow((ecgPhase - 0.052) / 0.024, 2.0)) * 0.28
						+ exp(-pow((ecgPhase - 0.16) / 0.055, 2.0)) * 0.16;
					float ecgLine = (1.0 - smoothstep(0.022, 0.058 + aaX, abs(acrossX - qrs))) * inCore;
					col = mix(col, cobaltBlue, ecgLine * ecgActive * 0.65);
					em += mix(cobaltBlue, voidRed, 0.30 * u_beat_pulse) * ecgLine * ecgActive * 0.42;
				}
				// N4 trapped narrow crimson edges
				float n4W = max(u_narrow_weight, smoothstep(173.3, 173.8, routeT));
				em += voidRed * edgeBevel * (0.18 + 0.62 * n4W);
			} else {
				// Deep purple night password search grid + beat-hopping bright cyan cursor
				vec2 searchUv = vec2((acrossX * 0.5 + 0.5) * 4.0, routeT * 2.2);
				vec2 sId = floor(searchUv);
				vec2 sFr = fract(searchUv);
				float gridLine = 1.0 - smoothstep(0.015, 0.045 + aaX, min(min(sFr.x, 1.0 - sFr.x), min(sFr.y, 1.0 - sFr.y)));
				float beatStep = floor(max(0.0, u_song_time - BEAT_OFFSET) / BEAT_SEC);
				float targetCol = floor(hash21(vec2(beatStep, 7.1)) * 4.0);
				float targetRow = floor(u_song_time * 2.2) + 1.0;
				float isCursor = step(abs(sId.x - targetCol), 0.1) * step(abs(sId.y - targetRow), 0.6);
				em += srgbToLin(vec3(0.46, 0.34, 0.78)) * gridLine * 0.22;
				em += cursorCyan * isCursor * (0.45 + 0.35 * u_beat_pulse);
				em += cursorCyan * edgeHairline * 0.26;
			}
		} else {
			// ----------------------------------------------------------------
			// CH.08 (184.90-212.362s): Amethyst Rose-Gold Heart -> Wireframe Shutdown -> Terminal Cursor
			// ----------------------------------------------------------------
			vec3 roseGold  = srgbToLin(vec3(0.95, 0.56, 0.66));
			vec3 loveGlow  = srgbToLin(vec3(1.00, 0.32, 0.50));
			vec3 termIvory = srgbToLin(vec3(0.96, 0.90, 0.72));

			if (routeT < 193.30) {
				// Amethyst faceted sheen + rose-gold veins + LOVE x3 triple heartbeat
				float lovePeak = max(
					exp(-pow((u_song_time - 191.495) / 0.12, 2.0)),
					max(exp(-pow((u_song_time - 191.723) / 0.12, 2.0)), exp(-pow((u_song_time - 192.014) / 0.12, 2.0)))
				);
				float diagFacet = 1.0 - smoothstep(0.018, 0.055 + aaX, abs(fract(acrossX * 1.6 + routeT * 0.9) - 0.5));
				float diagFacet2 = 1.0 - smoothstep(0.018, 0.055 + aaX, abs(fract(-acrossX * 1.6 + routeT * 0.9) - 0.5));
				float facetMask = max(diagFacet, diagFacet2);
				em += mix(roseGold, loveGlow, lovePeak) * (facetMask * (0.18 + 0.55 * lovePeak) * inCore + edgeBevel * (0.30 + 0.75 * lovePeak));
				rough = mix(0.62, 0.28, facetMask * 0.5 + lovePeak * 0.5);

				// P7 Rose-Gold Heart-Pulse Terrace (184.9-193.2s, AsymmetricSlabs):
				// Luminous rose-gold core boundary + dark-purple rose wing with pulsing ECG cardiac filaments
				if (isAsymmetricSlab) {
					vec3 darkRoseRim = srgbToLin(vec3(0.42, 0.11, 0.26));
					vec3 deepPlum    = srgbToLin(vec3(0.11, 0.06, 0.18));
					em += mix(roseGold, loveGlow, lovePeak) * (coreBoundSeam * (0.64 + 0.55 * lovePeak) + coreInnerRule * 0.24);
					if (inWing > 0.001) {
						float rimEdge = exp(-wingDist * 9.5);
						float pulseRing = exp(-pow(fract(wingDist * 0.65 - u_song_time * 0.72) - 0.22, 2.0) * 20.0);
						float ecgP7 = fract((routeT - u_song_time * 0.95) * 1.25) - 0.5;
						float ecgWave7 = exp(-pow(ecgP7 / 0.036, 2.0)) * 0.24
							- exp(-pow((ecgP7 + 0.05) / 0.025, 2.0)) * 0.10
							- exp(-pow((ecgP7 - 0.055) / 0.025, 2.0)) * 0.11;
						float ecgTrack = 1.0 - smoothstep(0.018, 0.055 + aaX, abs(fract(wingDist * 0.85) - (0.42 + ecgWave7)));
						float beatSurge = 0.34 + 0.66 * u_beat_pulse + 0.85 * lovePeak;

						vec3 wingCol7 = mix(baseCol * 0.80, deepPlum, 0.42);
						wingCol7 = mix(wingCol7, darkRoseRim, rimEdge * 0.72);
						vec3 wingEm7 = mix(roseGold, loveGlow, lovePeak * 0.85 + pulseRing * 0.35)
							* (ecgTrack * 0.34 * beatSurge + pulseRing * 0.22 * (0.45 + 0.55 * u_beat_pulse) + facetMask * 0.09);
						wingEm7 += darkRoseRim * rimEdge * 0.36;
						col = mix(col, wingCol7, inWing);
						em = mix(em, wingEm7, inWing) + mix(roseGold, loveGlow, lovePeak) * coreBoundSeam * (0.58 + 0.45 * lovePeak);
						rough = mix(rough, mix(0.66, 0.26, ecgTrack * 0.6 + pulseRing * 0.4), inWing);
					}
				}
			} else if (routeT < 207.20) {
				// Act 7 Decompile & Memory-Release Extinguish (193.30-207.20s):
				// Ahead (routeT >= u_song_time) stays 100% crisp cyan-ivory wireframe protecting C5 reverse readability;
				// behind player (passedAge > 0.18s) emits a brief free() flash then dims smoothly to near-black.
				float shutU = smoothstep(193.7, 206.4, routeT);
				vec2 wireUv = vec2((acrossX * 0.5 + 0.5) * 4.0, beatCoord);
				vec2 wf = fract(wireUv);
				float wire = 1.0 - smoothstep(0.018, 0.05 + aaX, min(min(wf.x, 1.0 - wf.x), min(wf.y, 1.0 - wf.y)));
				vec3 darkWireBase = srgbToLin(vec3(0.055, 0.050, 0.095));
				vec3 decompileCyan = srgbToLin(vec3(0.28, 0.88, 0.94));
				float coreFade = (1.0 - smoothstep(0.15, 0.92, absX)) * shutU;
				float passedAge = u_song_time - routeT;
				float releaseDim = 1.0 - smoothstep(0.18, 1.35, passedAge) * 0.92;
				float freeFlash = (passedAge > 0.08 && passedAge < 0.55)
					? exp(-pow((passedAge - 0.22) / 0.09, 2.0)) * 0.55
					: 0.0;
				col = mix(col, darkWireBase, clamp(coreFade * 0.78 + (1.0 - releaseDim) * 0.82, 0.0, 0.94));
				vec3 wireTint = mix(roseGold, mix(termIvory, decompileCyan, 0.45), shutU);
				em += wireTint * (wire * (0.18 + 0.26 * shutU) + edgeHairline * 0.53 + 0.058) * releaseDim;
				em += mix(decompileCyan, termIvory, 0.45) * (wire * 0.65 + edgeHairline * 0.85) * freeFlash;
			} else {
				// Final 5s: sleek obsidian-cyan terminal frame + cursor bar mirroring Ch.01 boot void
				float blink = smoothstep(-0.15, 0.15, sin(u_song_time * 5.2));
				float frameLine = smoothstep(0.86 - aaX, 0.94, absX);
				float cursorBar = smoothstep(210.8, 211.2, routeT) * (1.0 - smoothstep(211.7, 212.1, routeT)) * (1.0 - smoothstep(0.28, 0.38, absX));
				vec3 termCyan = srgbToLin(vec3(0.27, 0.88, 0.92));
				col = mix(baseCol, srgbToLin(vec3(0.048, 0.072, 0.105)), 0.58);
				em += termCyan * (frameLine * 0.44 + cursorBar * blink * 0.82);
				rough = mix(0.68, 0.32, frameLine);
			}
		}

		// Soft enamel edge and a brighter near field on the suspended track.
		if (!isFlushDecal && !isFloatIsland && routeT < 193.3) {
			float ahead = 1.0 - smoothstep(0.48, 2.8, abs(routeT - u_song_time));
			float day = smoothstep(0.14,0.42,u_floor_color.g);
			float rail = smoothstep(0.78 - aaX,0.95,absX)*outerCap;
			vec3 sheen = mix(u_accent_color,u_ink_color,0.22);
			col = mix(col, col * 0.77 + vec3(0.035,0.024,0.022), day * rail * 0.87);
			col = mix(col, col * 1.24, inCore * ahead * (1.0-day));
			em += sheen * (1.0-day) * (0.023*inCore + rail * (0.085 + 0.08*ahead));
			if (routeT > 74.39 && routeT < 103.55) {
				col = mix(col,vec3(0.34,0.125,0.068),rail * 0.49);
			}
		}

		// Global narrow-corridor N1-N4 subtle edge reinforcement (skip FlushDecal, EXEC x12 unified islands, and Zone A/B)
		if (!isFlushDecal && !isFloatIsland && u_narrow_weight > 0.01 && (routeT < 44.50 || routeT > 55.62) && (routeT < 159.00 || routeT > 162.72)) {
			vec3 dangerCrimson = srgbToLin(vec3(1.0, 0.14, 0.24));
			em += dangerCrimson * edgeHairline * u_narrow_weight * (0.35 + 0.30 * u_beat_pulse);
		}

		// Jump-pad end-cap bevel highlight (segMode == 3.0)
		if (isJumpPad && hasBounds > 0.5) {
			float padEdge = 1.0 - smoothstep(0.04, 0.18, capDistM);
			em += u_accent_color * padEdge * 0.45;
		}
	} else {
		// --------------------------------------------------------------------
		// 3. Side Walls, Cornice, Skirt & Underside Faces
		// --------------------------------------------------------------------
		rough = 0.78;
		metal = 0.08;
		if (isFlushDecal) {
			col = baseCol;
			em = vec3(0.0);
			rough = 0.80;
			metal = 0.04;
		} else if (isFloatIsland) {
			// Floating island armored flank + hover aura (outer top rim handled cleanly by unified ExecIslandBorder)
			vec3 islandMetal = srgbToLin(vec3(0.085, 0.095, 0.132));
			vec3 coolRed     = srgbToLin(vec3(1.00, 0.15, 0.25));
			float execPulse  = 0.78 + 0.32 * u_half_bar_pulse + 0.14 * u_beat_pulse;
			col = mix(baseCol, islandMetal * v_tint, 0.78);
			rough = 0.40;
			metal = 0.38;
			if (isSide) {
				float lowerSkirt = smoothstep(0.24, 0.44, depthBelowDeck);
				em += coolRed * lowerSkirt * 0.62 * execPulse;
			} else {
				em += coolRed * 0.58 * execPulse;
			}
		} else if (isVoidFragment) {
			// The Faded Ch.07A floating ice-blue cut-stone flank & underside
			vec3 iceSide = srgbToLin(vec3(0.58, 0.71, 0.86));
			vec3 iceGlint = srgbToLin(vec3(0.90, 0.96, 1.00));
			col = mix(baseCol, iceSide * v_tint, 0.56);
			rough = 0.42;
			metal = 0.16;
			if (isSide) {
				float topChamfer = 1.0 - smoothstep(0.015, 0.075, depthBelowDeck);
				em += iceGlint * topChamfer * 0.28;
			}
		} else if (isSide) {
			// Subtle top cornice rim highlight for crisp architectural separation above sunken stages
			float topSeam = 1.0 - smoothstep(0.015, 0.07, depthBelowDeck);
			float accentAmt = isAsymmetricSlab ? 0.22 : 0.10;
			em += u_accent_color * topSeam * accentAmt;
		}
	}

	// Overlay 8x8 rear-erase crimson deletion scanline (applies uniformly to top + sides + underside)
	if (eraseAmt > 0.001) {
		vec3 eraseCrimson = srgbToLin(vec3(0.910, 0.157, 0.231)); // #e8283b
		col = mix(col, eraseCrimson * 0.35, eraseEdgeGlow * 0.80);
		em += eraseCrimson * (eraseEdgeGlow * 2.15 + eraseGridLine * 0.55);
	}
	if (wireCrestGlow > 0.001) {
		em += wireThemeCol * wireCrestGlow * 1.15;
	}

	if (wireHollowOnly) {
		col = wireThemeCol * 0.28;
		em = wireThemeCol * (0.72 + 0.24 * u_beat_pulse) * wireFrameMask;
		rough = 0.35;
		metal = 0.20;
	}

	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = clamp(rough, 0.12, 0.95);
	METALLIC = clamp(metal, 0.0, 0.85);
	SPECULAR = 0.52;
}
