shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screenTexture : hint_screen_texture, repeat_disable, filter_linear;
uniform highp float songTime = 0.0;
uniform vec2 playerUV = vec2(0.5, 0.62);
uniform float rgbAmount : hint_range(0.0, 1.0) = 0.0;
uniform float tearAmount : hint_range(0.0, 1.0) = 0.0;
uniform float scanAmount : hint_range(0.0, 1.0) = 0.0;
uniform float noiseAmount : hint_range(0.0, 1.0) = 0.0;
uniform float invertAmount : hint_range(0.0, 1.0) = 0.0;
uniform float redAmount : hint_range(0.0, 1.0) = 0.0;
uniform float vignetteAmount : hint_range(0.0, 1.0) = 0.0;
uniform float blindAmount : hint_range(0.0, 1.0) = 0.0;
uniform float contrast : hint_range(0.5, 1.5) = 1.0;
uniform float saturation : hint_range(0.0, 1.5) = 1.0;
uniform float scanlines : hint_range(0.0, 1.0) = 0.12;
uniform float beatPulse : hint_range(0.0, 1.0) = 0.0;
uniform float vocalEnv : hint_range(0.0, 1.0) = 0.0;
uniform float prismAmount : hint_range(0.0, 1.0) = 0.0;
uniform float letterboxAmount : hint_range(0.0, 1.0) = 0.0;
uniform float crtShutdown : hint_range(0.0, 1.0) = 0.0;
uniform float warmthShift : hint_range(-1.0, 1.0) = 0.0;
uniform float execPart : hint_range(0.0, 2.0) = 0.0;
uniform float execBurst : hint_range(0.0, 1.0) = 0.0;
uniform float postMix : hint_range(0.0, 1.0) = 1.0;

highp float hash21(highp vec2 value) {
	highp vec3 p3 = fract(vec3(value.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	highp vec2 res = vec2(1.0) / max(SCREEN_PIXEL_SIZE, vec2(0.00001));
	highp float minDim = max(min(res.x, res.y), 1.0);
	vec2 metricScale = res / minDim;
	float isPortrait = clamp((1.0 - res.x / max(res.y, 1.0)) * 2.35, 0.0, 1.0);

	highp float frame = mod(floor(songTime * 24.0), 977.0);
	float coreProtectRadius = mix(0.21, 0.225, isPortrait);
	float playerMetricDist = length((uv - playerUV) * metricScale);
	float protection = mix(0.12, 1.0, smoothstep(coreProtectRadius, coreProtectRadius + 0.14, playerMetricDist));
	float edge = max(smoothstep(0.26, 0.48, abs(uv.x - 0.5)), smoothstep(0.30, 0.49, abs(uv.y - 0.5)));
	highp float row = floor(uv.y * (120.0 * metricScale.y));

	vec2 sampleUV = uv;
	if (tearAmount > 0.001) {
		float tearGate = step(0.93, hash21(vec2(row, frame)));
		float tearSpan = mix(0.045, 0.034, isPortrait);
		float displacement = (hash21(vec2(frame, row + 7.0)) - 0.5) * tearGate * tearSpan * tearAmount * protection;
		sampleUV = clamp(uv + vec2(displacement, 0.0), vec2(0.001), vec2(0.999));
	}

	// Sample 1 of <= 3 total textureLod calls
	vec3 color = textureLod(screenTexture, sampleUV, 0.0).rgb;
	vec3 baseColor = color;

	float prismOuter = 0.0;
	vec2 radialUvDir = vec2(1.0, 0.0);
	if (prismAmount > 0.001) {
		prismOuter = smoothstep(coreProtectRadius, coreProtectRadius + 0.18, playerMetricDist);
		if (prismOuter > 0.001) {
			vec2 deltaMetric = (uv - playerUV) * metricScale;
			radialUvDir = (deltaMetric / max(playerMetricDist, 0.0001)) / max(metricScale, vec2(0.0001));
		}
	}

	// Samples 2 & 3 of <= 3 total textureLod calls (shared between rgbAmount and prismAmount)
	if (rgbAmount > 0.001 || (prismAmount > 0.001 && prismOuter > 0.001)) {
		vec2 chromaOffset = vec2(0.0);
		if (rgbAmount > 0.001) {
			float rgbScale = mix(1.0, 1.25, isPortrait);
			float rgbShift = rgbAmount * protection * rgbScale * (0.0005 + 0.0021 * hash21(vec2(row, frame + 3.0)));
			chromaOffset.x += rgbShift;
		}
		if (prismAmount > 0.001 && prismOuter > 0.001) {
			float prismDisperse = prismAmount * prismOuter * (0.0011 + 0.0006 * beatPulse);
			chromaOffset += radialUvDir * prismDisperse;
		}
		color.r = textureLod(screenTexture, clamp(sampleUV + chromaOffset, vec2(0.001), vec2(0.999)), 0.0).r;
		color.b = textureLod(screenTexture, clamp(sampleUV - chromaOffset, vec2(0.001), vec2(0.999)), 0.0).b;
	}

	if (scanAmount > 0.001) {
		float scanPulse = (blindAmount > 0.001) ? 0.0 : beatPulse;
		float scanY = fract(songTime * 0.37 + scanPulse * 0.055);
		float scanDistance = abs(uv.y - scanY);
		float scanBand = 1.0 - smoothstep(0.008, 0.035 + scanPulse * 0.009, scanDistance);
		vec3 scanColor = uv.y < scanY ? vec3(1.0, 0.08, 0.16) : vec3(0.04, 0.90, 1.0);
		color = mix(color, scanColor, scanBand * scanAmount * protection * (0.095 + scanPulse * 0.035));
	}

	if (noiseAmount > 0.001 || invertAmount > 0.001) {
		highp vec2 streak = vec2(floor(uv.x * mix(10.0, 6.0, isPortrait)), floor(uv.y * (270.0 * metricScale.y)));
		if (noiseAmount > 0.001) {
			float streakNoise = hash21(streak + vec2(frame, frame * 0.31));
			float streakGate = step(0.86, streakNoise) * edge;
			color = mix(color, vec3(streakNoise), streakGate * noiseAmount * protection * 0.30);
		}
		if (invertAmount > 0.001) {
			float inverseMask = step(0.92, hash21(streak + vec2(frame * 0.67, 91.0))) * edge;
			color = mix(color, vec3(1.0) - color, inverseMask * invertAmount * protection * 0.70);
		}
	}

	if (redAmount > 0.001) {
		float inkLuma = dot(color, vec3(0.2126, 0.7152, 0.0722));
		float highlight = 1.0 - smoothstep(0.62, 0.90, inkLuma);
		// Preserve 159.01-162.72s high-red execution look 100%; add edge heartbeat boost on moderate redAmount
		float redBeatBoost = 1.0 + beatPulse * 0.16 * edge * (1.0 - smoothstep(0.70, 0.90, redAmount));
		float redMix = min(0.88, redAmount * redBeatBoost * protection * 0.72) * highlight;
		color = mix(color, color * vec3(1.16, 0.63, 0.68) + vec3(0.035, 0.0, 0.0), redMix);
		if (redAmount > 0.78) {
			float executionLuma = dot(color, vec3(0.2126, 0.7152, 0.0722));
			color = mix(color, vec3(executionLuma * 1.16 + 0.025, executionLuma * 0.12, executionLuma * 0.19), smoothstep(0.78, 1.0, redAmount) * 0.76 * highlight);
		}
	}

	if (tearAmount + scanAmount > 0.001) {
		float flash = min(0.10, (tearAmount + scanAmount) * 0.05) * step(0.96, hash21(vec2(frame, 318.0))) * edge * protection;
		color = mix(color, vec3(1.0), flash);
	}

	// MV EXECUTION 3-Part visual effects (0 extra texture samples, coreProtectRadius strictly guarded):
	// Part 2 (execPart 0->1, MV 02:31.75): vertical CRT static columns + cold-grey sprocket film edges + onset glitch burst
	// Part 3 (execPart 1->2, MV 02:35.25): blood-crimson macroblock corruption + crimson sprocket edges + crimson surge burst
	if (execPart > 0.001 || execBurst > 0.001) {
		float part2W = clamp(execPart, 0.0, 1.0) * (1.0 - clamp(execPart - 1.0, 0.0, 1.0));
		float part3W = clamp(execPart - 1.0, 0.0, 1.0);
		float outerMask = smoothstep(coreProtectRadius + 0.06, coreProtectRadius + 0.30, playerMetricDist);
		float borderBias = 0.28 + 0.72 * edge;
		float edgeX = abs(uv.x - 0.5);
		float sprocketBand = smoothstep(0.456, 0.468, edgeX);
		float sprocketHole = step(0.46, fract(uv.y * 24.0 + floor(songTime * 12.0) * 0.25));

		if (part2W > 0.001) {
			float colIdx = floor(uv.x * mix(240.0, 140.0, isPortrait));
			float colNoise = hash21(vec2(colIdx, frame * 0.73));
			float vertStatic = (colNoise - 0.5) * 0.14 * part2W * outerMask * borderBias * (0.65 + execBurst * 0.75);
			float lum2 = dot(color, vec3(0.2126, 0.7152, 0.0722));
			// Desaturate outer viewport toward MV cold monochrome CRT static while keeping upcoming cards clear
			color = mix(color, vec3(lum2) * vec3(0.96, 1.00, 1.06), part2W * outerMask * borderBias * (0.30 + execBurst * 0.30));
			color += vec3(vertStatic);
			// Film-strip side sprocket rails (MV 02:31.75 edges)
			color = mix(color, vec3(0.06, 0.08, 0.10) + vec3(0.22, 0.26, 0.30) * sprocketHole, sprocketBand * part2W * (0.52 + execBurst * 0.34));
			if (execBurst > 0.001) {
				float sliceMask = step(0.89, hash21(vec2(floor(uv.y * 42.0), frame + 13.0))) * outerMask * borderBias;
				color = mix(color, vec3(1.0) - color, sliceMask * execBurst * 0.28);
			}
		}

		if (part3W > 0.001) {
			highp vec2 mCell = floor(uv * vec2(mix(36.0, 22.0, isPortrait), 20.0));
			float mVal = hash21(mCell + vec2(frame * 0.5, frame * 0.19));
			float mGate = step(0.70, mVal) * outerMask * borderBias;
			float colIdx3 = floor(uv.x * mix(190.0, 115.0, isPortrait));
			float redStatic = hash21(vec2(colIdx3, frame + 41.0)) * outerMask * edge;
			float lum3 = dot(color, vec3(0.2126, 0.7152, 0.0722));
			vec3 crimsonBlock = vec3(0.32 + 0.30 * mVal, 0.015, 0.032);
			// MV 02:35.25 blood-crimson macroblock corruption across outer dark void
			float darkBias = 1.0 - smoothstep(0.38, 0.78, lum3);
			color = mix(color, crimsonBlock, mGate * darkBias * part3W * (0.32 + execBurst * 0.34));
			color += vec3(0.18, 0.01, 0.022) * redStatic * part3W * (0.24 + execBurst * 0.42);
			// Crimson-lit film-strip side sprocket bars (MV 02:35.25 edges)
			color = mix(color, vec3(0.12, 0.01, 0.02) + vec3(0.54, 0.04, 0.08) * sprocketHole, sprocketBand * part3W * (0.58 + execBurst * 0.30));
			if (execBurst > 0.001) {
				float redTearBand = step(0.87, hash21(vec2(floor(uv.y * 50.0), frame + 77.0))) * outerMask * borderBias;
				color = mix(color, vec3(0.92, 0.06, 0.13), redTearBand * execBurst * 0.24);
			}
		}
	}

	if (prismAmount > 0.001 && prismOuter > 0.001) {
		float waveRate = 2.6 + beatPulse * 0.45 + vocalEnv * 0.35;
		float waveBase = 0.5 + 0.5 * sin(playerMetricDist * 26.0 - songTime * waveRate);
		float waveFine = 0.5 + 0.5 * sin(playerMetricDist * 52.0 - songTime * (waveRate * 1.45));
		float ringMain = waveBase * waveBase * waveBase * waveBase;
		float ringFine = waveFine * waveFine * waveFine * waveFine * waveFine * waveFine;
		float ringFade = 1.0 - smoothstep(0.36, 1.08, playerMetricDist);
		float ringMask = (ringMain * 0.65 + ringFine * 0.35) * prismOuter * ringFade;
		float hueMix = 0.5 + 0.5 * sin(playerMetricDist * 8.5 - songTime * 1.35);
		vec3 coolPrism = vec3(0.24, 0.86, 1.0);
		vec3 warmPrism = vec3(1.0, 0.78, 0.38);
		vec3 rosePrism = vec3(0.95, 0.38, 0.76);
		vec3 prismTint = mix(coolPrism, warmPrism, clamp(hueMix * 0.68 + max(warmthShift, 0.0) * 0.55, 0.0, 1.0));
		prismTint = mix(prismTint, rosePrism, smoothstep(0.65, 1.0, hueMix) * 0.35);
		float prismLuma = dot(color, vec3(0.2126, 0.7152, 0.0722));
		float paperAtten = mix(1.0, 0.52, smoothstep(0.65, 0.90, prismLuma));
		float prismStrength = prismAmount * (0.055 + 0.035 * max(beatPulse, vocalEnv)) * paperAtten;
		color += prismTint * ringMask * prismStrength;
	}

	if (abs(warmthShift) > 0.001) {
		float wAmt = clamp(warmthShift, -1.0, 1.0);
		float wLuma = dot(color, vec3(0.2126, 0.7152, 0.0722));
		float outerWeight = 0.45 + 0.55 * smoothstep(coreProtectRadius, coreProtectRadius + 0.24, playerMetricDist);
		if (wAmt > 0.0) {
			vec3 warmMult = mix(vec3(1.0), vec3(1.10, 1.03, 0.88), wAmt);
			float softRoll = 1.0 - smoothstep(0.75, 0.98, wLuma);
			vec3 warmGlow = vec3(0.10, 0.06, 0.022) * wAmt * (0.35 + 0.65 * edge) * softRoll * outerWeight;
			color = mix(color, color * warmMult, 0.85) + warmGlow;
		} else {
			float cAmt = -wAmt;
			vec3 coolMult = mix(vec3(1.0), vec3(0.89, 0.96, 1.11), cAmt);
			float darkRoll = 1.0 - smoothstep(0.72, 0.96, wLuma);
			vec3 coolTint = vec3(0.015, 0.035, 0.072) * cAmt * (0.30 + 0.70 * edge) * darkRoll * outerWeight;
			color = mix(color, color * coolMult, 0.85) + coolTint;
		}
	}

	float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(luminance), color, saturation);
	color = (color - vec3(0.5)) * mix(1.0,contrast,0.72) + vec3(0.5);
	float shadow = 1.0 - smoothstep(0.0,0.24,luminance);
	color += vec3(0.009,0.014,0.031) * shadow;
	color -= max(color - vec3(0.82), vec3(0.0)) * 0.22;
	color += vec3(0.019,0.008,0.0) * smoothstep(0.74,1.0,luminance);
	highp vec2 pixel = floor(uv / max(SCREEN_PIXEL_SIZE, vec2(0.00001)));
	if (scanlines > 0.001) {
		float lineParity = step(0.5, fract(pixel.y * 0.5));
		color *= 1.0 - lineParity * scanlines * 0.055 * mix(0.4, 1.0, protection);
	}
	float grain = hash21(pixel + vec2(frame * 17.0, frame * 3.0)) - 0.5;
	color += vec3(grain * (0.008 + noiseAmount * 0.012 * edge) * mix(0.4, 1.0, protection));
	vec2 vigScale = mix(vec2(1.0, 0.85), vec2(0.85, 1.0), isPortrait);
	float vignette = smoothstep(0.26, 0.76, length((uv - vec2(0.5)) * vigScale));
	color *= 1.0 - vignette * (0.07 + vignetteAmount * 0.22);

	if (letterboxAmount > 0.001) {
		float lb = clamp(letterboxAmount, 0.0, 1.0);
		float barSizeY = mix(0.065, 0.035, isPortrait) * lb;
		float edgeDistY = min(uv.y, 1.0 - uv.y);
		float pxY = max(SCREEN_PIXEL_SIZE.y, 0.0005);
		float barMaskY = 1.0 - smoothstep(max(barSizeY - pxY * 1.5, 0.0), barSizeY + pxY * 1.5, edgeDistY);
		float lineDeltaY = (edgeDistY - barSizeY) / max(pxY * 1.6, 0.0014);
		float borderLineY = exp(-(lineDeltaY * lineDeltaY)) * lb;

		float sideDarken = 0.0;
		if (isPortrait > 0.01) {
			float barSizeX = 0.035 * lb * isPortrait;
			float edgeDistX = min(uv.x, 1.0 - uv.x);
			sideDarken = (1.0 - smoothstep(0.0, barSizeX + 0.025, edgeDistX)) * 0.42 * lb * isPortrait;
		}

		vec3 barInk = vec3(0.015, 0.018, 0.028);
		vec3 accentLine = mix(vec3(0.92, 0.20, 0.28), vec3(0.96, 0.78, 0.42), clamp(warmthShift * 0.5 + 0.5, 0.0, 1.0));
		color = mix(color, barInk, clamp(barMaskY * 0.92 + sideDarken, 0.0, 0.94));
		color += accentLine * borderLineY * (0.42 + 0.22 * beatPulse);
	}

	if (crtShutdown > 0.001) {
		float sd = clamp(crtShutdown, 0.0, 1.0);
		float protectCore = smoothstep(coreProtectRadius, coreProtectRadius + 0.16, playerMetricDist);
		float yFromCenter = abs(uv.y - 0.5) * 2.0;
		float xFromCenter = abs(uv.x - 0.5) * 2.0;
		float collapseStart = mix(0.96, 0.72, sd);
		float vertCurtain = smoothstep(collapseStart, 1.0, yFromCenter);
		float cornerShade = smoothstep(0.70, 1.25, length(vec2(xFromCenter * 0.75, yFromCenter)));
		float shutdownMask = clamp(vertCurtain * 0.85 + cornerShade * 0.32 * sd, 0.0, 0.88) * protectCore;
		color = mix(color, vec3(0.012, 0.014, 0.024), shutdownMask * sd);

		float edgeBeamD = (yFromCenter - collapseStart) / 0.022;
		float beamEdge = exp(-(edgeBeamD * edgeBeamD)) * sd;
		float centerBeamD = (uv.y - playerUV.y) / 0.012;
		float centerBeam = exp(-(centerBeamD * centerBeamD)) * (0.25 + 0.75 * xFromCenter) * protectCore * sd;
		vec3 phosphorCol = mix(vec3(0.78, 0.92, 1.0), vec3(1.0, 0.82, 0.54), clamp(0.35 + warmthShift * 0.4, 0.0, 1.0));
		color += phosphorCol * (beamEdge * 0.34 + centerBeam * 0.18);
	}

	if (blindAmount > 0.001) {
		float targetInner = mix(0.21, 0.225, isPortrait);
		float startInner = mix(0.88, 1.08, isPortrait);
		float feather = mix(0.13, 0.115, isPortrait);
		float innerRadius = mix(startInner, targetInner, blindAmount);
		float outerRadius = innerRadius + feather;
		vec2 irisCenter = playerUV;
		if (res.x < res.y) {
			float xMargin = min(outerRadius + 0.038, 0.48);
			irisCenter.x = clamp(irisCenter.x, xMargin, 1.0 - xMargin);
			float yMarginBottom = min((outerRadius + 0.04) / metricScale.y, 0.42);
			irisCenter.y = clamp(irisCenter.y, 0.18, 1.0 - yMarginBottom);
		}
		vec2 blindDelta = (uv - irisCenter) * metricScale;
		float blindDist = length(blindDelta);
		float shutterMask = smoothstep(innerRadius, outerRadius, blindDist);
		float rimDelta = (blindDist - innerRadius) / 0.026;
		float rimGlow = exp(-(rimDelta * rimDelta)) * blindAmount;
		float ringDelta = (blindDist - (innerRadius + 0.044)) / 0.0055;
		float apertureRing = exp(-(ringDelta * ringDelta)) * blindAmount;
		vec3 blindInk = vec3(0.018, 0.026, 0.045);
		vec3 rimTint = mix(vec3(0.28, 0.78, 0.92), vec3(0.88, 0.22, 0.32), 0.45 + 0.45 * sin(songTime * 6.0));
		color = mix(color, blindInk, shutterMask * 0.93 * blindAmount);
		color += rimTint * (rimGlow * 0.26 + apertureRing * 0.14);
	}

	color = mix(baseColor, color, postMix);
	COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
