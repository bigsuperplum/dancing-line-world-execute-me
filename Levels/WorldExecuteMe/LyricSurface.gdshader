shader_type spatial;
render_mode cull_disabled;

uniform float songTime;
uniform float beat;
uniform float switchAt = -1.0;
uniform float keyAt = -1.0;
uniform float powerOff = 0.0;
varying float sheetX;

const vec3 ALONG = vec3(0.7071067812, 0.0, 0.7071067812);
const vec3 SIDE = vec3(-0.7071067812, 0.0, 0.7071067812);

float stroke(float v, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(v));
}
float grid(vec2 p, float pitch, float thickness, float aa) {
	vec2 d = abs(fract(p / pitch + 0.5) - 0.5) * pitch;
	return stroke(min(d.x, d.y), thickness, aa) * (1.0 - smoothstep(0.14, 0.45, aa / pitch));
}
float circle(vec2 p, float r, float aa) {
	return 1.0 - smoothstep(r, r + aa, length(p));
}
float gauss(float x, float w) {
	float d = x / w;
	return exp(-d * d);
}
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float dataWaveTime(float st) {
	float el = max(0.0, st - 6.64);
	float bStep = el / 0.2308;
	float bSnap = floor(bStep) + smoothstep(0.0, 0.45, fract(bStep));
	return 7.56 + 0.40 * smoothstep(6.64, 6.80, st) + bSnap * 0.33;
}
float countBounce(float t, float st, float c) {
	float dt = st - c;
	if (dt <= 0.0 || dt >= 0.34) {
		return 0.0;
	}
	float hit = smoothstep(0.0, 0.025, dt) * (1.0 - smoothstep(0.24, 0.34, dt));
	float wave = -0.08 * exp(-dt * 9.5) * cos(dt * 18.0) * hit;
	return wave * gauss(t - (c + 0.85), 0.95);
}
float countGrating(float x, float st, float c, float aa) {
	float dt = st - c;
	if (dt <= 0.0 || dt >= 0.44) {
		return 0.0;
	}
	float fade = exp(-dt * 6.5) * (1.0 - smoothstep(0.32, 0.44, dt));
	float rings = stroke(mod(abs(x) - dt * 14.0, 0.95) - 0.475, 0.055, aa);
	float shock = stroke(abs(x) - dt * 16.0, 0.14, aa);
	return (rings * 0.72 + shock * 0.95) * fade;
}
void applyRoll(inout vec3 v, inout vec3 n, float u, float ang, float yCap) {
	if (abs(ang) <= 0.0001) {
		return;
	}
	float c = cos(ang);
	float s = sin(ang);
	v += SIDE * (u * (c - 1.0));
	float uY = yCap > 0.0 ? sign(u) * min(abs(u), yCap) : u;
	v.y += uY * s;
	float ns = dot(n, SIDE);
	float ny = n.y;
	n += SIDE * (ns * (c - 1.0) - ny * s);
	n.y = ns * s + ny * c;
}
float mvPointerPhi(float st) {
	float stopDeg = 360.0;
	float stepDeg = 60.0;
	float period = 0.9230769231;
	float snapDur = 0.42;
	float finalEnd = 94.98;
	float s = st - (finalEnd - snapDur);
	float deg = stopDeg;
	if (s < snapDur) {
		float cyc = floor(s / period);
		float ft = s - cyc * period;
		float u = clamp(ft / snapDur, 0.0, 1.0);
		float eased = u * u * (3.0 - 2.0 * u);
		deg = stopDeg + (cyc - 1.0 + eased) * stepDeg;
	}
	return deg * 0.017453292519943295;
}

void vertex() {
	sheetX = (VERTEX.z - VERTEX.x + 2.0) * 0.70710678;
	float t = UV.y;
	float u = UV.x;
	float span = max(UV2.x, 0.01);
	float kind = UV2.y;
	float ahead = t - songTime;
	float lockStd = smoothstep(0.42, 0.78, ahead);
	float lockSnap = smoothstep(0.42, 0.66, ahead);
	bool canDeform = (COLOR.g <= 0.125)
		&& (COLOR.r <= 0.01)
		&& (t < 192.68)
		&& !(t >= 147.65 && t < 158.95)
		&& !(t >= 78.00 && t < 80.90);

	if (canDeform) {
		// Rigid 180 deg flip slabs (#5, #14, #24): keep pre-flip (p=0) curved/tapered silhouette 100% seamless with neighbors
		if (t < 147.0 && COLOR.b > 0.01) {
			int fIdx = int(floor(COLOR.b * 16.0));
			float fStart = 0.0;
			float fEnd = 1.0;
			if (t < 20.0) {
				fStart = 6.64 + float(fIdx) * 0.46;
				fEnd = fStart + 0.42;
			} else if (t < 70.0) {
				float adS[5] = float[5](54.02, 54.36, 54.68, 54.96, 55.22);
				float adE[5] = float[5](54.48, 54.84, 55.16, 55.44, 55.70);
				int sI = clamp(fIdx, 0, 4);
				fStart = adS[sI];
				fEnd = adE[sI];
			} else {
				float fmS[4] = float[4](90.72, 91.12, 91.50, 91.85);
				float fmE[4] = float[4](91.18, 91.60, 92.00, 92.36);
				int fI = clamp(fIdx, 0, 3);
				fStart = fmS[fI];
				fEnd = fmE[fI];
			}
			float pFlip = smoothstep(fStart, fEnd, songTime);
			float preDx = (COLOR.a - 0.5) * 8.0;
			VERTEX += SIDE * (preDx * (1.0 - pFlip));
		}

		// #1 (0.23-1.81s): Switch on the power line — pre-switchAt sunk -0.22m, surge wave pops up +0.22m
		if (t > 0.15 && t < 1.86) {
			float e1 = smoothstep(0.15, 0.36, t) * (1.0 - smoothstep(1.66, 1.86, t)) * lockStd;
			float pop1 = 0.0;
			float snap1 = 0.0;
			if (switchAt >= 0.0) {
				float age1 = songTime - switchAt - max(0.0, t - 0.30) * 0.34;
				pop1 = smoothstep(0.0, 0.24, age1);
				snap1 = gauss(age1 - 0.14, 0.09) * step(0.0, age1) * 0.055;
			}
			VERTEX.y += (-0.22 * (1.0 - pop1) + snap1) * e1;
		}

		// #4 (5.52-7.50s): OBJECT CREATION — squeeze inward toward spine (0.22 -> 1.0) & extrude up (early-settle before jaw)
		if (t > 5.42 && t < 7.56) {
			float e4 = smoothstep(5.42, 5.75, t) * (1.0 - smoothstep(7.32, 7.56, t));
			float sq4 = smoothstep(1.35, 2.45, ahead) * e4;
			float uScale4 = mix(1.0, 0.22, sq4);
			VERTEX += SIDE * (u * (uScale4 - 1.0));
			VERTEX.y -= 0.28 * sq4;
		}

		// #5 (7.56-11.16s): lead-in ripple before the 6 rigid 180 deg split-flap rows (8.40-11.16s) in LyricRoad.gd
		if (t > 7.54 && t < 8.40) {
			float e5 = smoothstep(7.54, 7.68, t) * (1.0 - smoothstep(8.26, 8.40, t)) * lockStd;
			float act5 = smoothstep(6.62, 6.66, songTime);
			if (act5 > 0.001 && e5 > 0.001) {
				float waveT5 = dataWaveTime(songTime);
				float prog5 = act5 * (1.0 - smoothstep(waveT5 - 0.12, waveT5 + 0.34, t));
				VERTEX.y -= 0.06 * sin(prog5 * PI) * e5;
			}
		}

		// #6 (11.22-14.05s): SIMULATION — upgraded drop with alternating left/right +/-22 deg roll-in (early-settle for sightline)
		if (t > 11.18 && t < 14.05) {
			float e6 = smoothstep(11.18, 11.65, t) * (1.0 - smoothstep(13.75, 14.05, t));
			VERTEX.y -= 2.6 * smoothstep(2.25, 4.40, ahead) * smoothstep(11.20, 12.30, t) * (1.0 - smoothstep(13.80, 14.05, t));
			float roll6 = 0.384 * sin((t - 11.22) * 3.70) * smoothstep(1.48, 2.75, ahead) * e6;
			applyRoll(VERTEX, NORMAL, u, roll6, 0.0);
		}

		// #8 (29.45-33.48s): set of points / DIMENSION — strictly flat blueprint vellum deck for landed 3D points & dimension frames

		// #10 & #11 (37.22-44.52s): unified water-ripple sine wave with 760ms freeze-frame arrest on LIMITATIONS (43.62-44.38s)
		// Keep E02 takeoff deck (37.18-38.35s) & landing lip (38.65-38.92s) strictly flat so JumpPadVisual, CliffEdgeFunnel & Projection never clip.
		if (t > 38.92 && t < 44.82) {
			float wTimeV = songTime;
			if (songTime >= 43.56 && songTime < 44.52) {
				float bUV = clamp((songTime - 43.56) / 0.06, 0.0, 1.0);
				float frozenV = 43.56 + 0.03 * (2.0 * bUV - bUV * bUV);
				wTimeV = mix(frozenV, songTime, smoothstep(44.38, 44.52, songTime));
			}
			float waterVertEnv = smoothstep(38.92, 39.32, t) * (1.0 - smoothstep(44.50, 44.82, t)) * lockStd;
			float waterAmpV = mix(0.34, 1.05, smoothstep(41.05, 42.10, t));
			VERTEX += SIDE * (waterAmpV * sin(t * 7.4 - wTimeV * 5.6) * waterVertEnv);
		}

		// #12 (44.55-48.32s): Switch my current AC to DC — HERO NO-SPOILER bold amplified AC sine -> Rectification Snap at 47.04s!
		if (t > 44.50 && t < 48.85) {
			float acTimeV = songTime;
			if (songTime >= 43.56 && songTime < 44.52) {
				float abUV = clamp((songTime - 43.56) / 0.06, 0.0, 1.0);
				float frozenTV = 43.56 + 0.03 * (2.0 * abUV - abUV * abUV);
				acTimeV = mix(frozenTV, songTime, smoothstep(44.38, 44.52, songTime));
			}
			float acLock = smoothstep(0.28, 0.62, ahead);
			float acEnv = smoothstep(44.50, 44.82, t) * (1.0 - smoothstep(48.42, 48.82, t)) * acLock;
			float acAmp = mix(1.85, 2.75, smoothstep(46.25, 47.00, t));
			float acWave = sin(t * 7.4 - acTimeV * 5.6);
			float acGain = 1.0;
			if (songTime >= 47.04) {
				float dcFront = 47.04 + (songTime - 47.04) * 7.2;
				float dcAge = (dcFront - t) / 7.2;
				if (dcAge > 0.0) {
					float uSnap = clamp(dcAge / 0.30, 0.0, 1.0);
					acGain = (1.0 - smoothstep(0.0, 1.0, uSnap)) * exp(-uSnap * 3.8) * cos(uSnap * PI * 1.5);
				}
			}
			VERTEX += SIDE * (acAmp * acWave * acGain * acEnv);
		}

		// #13 (49.79-51.42s): Dizzy so dizzy — alternating +/-20 deg helical spiral roll around ALONG
		if (t > 49.55 && t < 51.62) {
			float e13 = smoothstep(49.55, 49.85, t) * (1.0 - smoothstep(51.32, 51.62, t));
			float lock13 = smoothstep(0.46, 0.86, ahead);
			float roll13 = 0.349 * sin((t - 49.70) * 5.2 - songTime * 3.6) * e13 * lock13;
			applyRoll(VERTEX, NORMAL, u, roll13, 0.0);
		}

		// #14 (51.72-56.92s): real rigid 180 deg backward pitch-flip tablets live in LyricRoad.gd (54.92-56.92s).

		// #17 (63.35-66.62s): SATISFACTION — 3D radial wave crest (+0.28m) expanding ahead of feet
		if (t > 63.35 && t < 66.70) {
			float e17 = smoothstep(63.35, 63.75, t) * (1.0 - smoothstep(66.35, 66.70, t)) * lockStd;
			float c17 = 0.5 + 0.5 * cos((t - songTime) * 5.2 - songTime * 3.0);
			VERTEX.y += 0.28 * (c17 * c17 * c17) * e17;
		}

		// #18 (68.45-70.05s): run the EXECUTION — crisp guillotine crack shock dip at wavefront
		if (t > 68.45 && t < 70.05 && songTime >= 68.58) {
			float gAct = smoothstep(68.58, 68.64, songTime);
			float gFront = 68.45 + max(0.0, songTime - 68.60) * 5.5;
			float e18 = smoothstep(68.45, 68.62, t) * (1.0 - smoothstep(69.85, 70.05, t)) * lockStd;
			VERTEX.y -= 0.18 * gAct * gauss(t - gFront, 0.22) * e18;
		}

		// #20 (74.39-77.78s): eggplant / NUTRIENTS — ahead leaf margins curl inward/upward (+/-24 deg) & unfurl flat
		if (t > 74.40 && t < 77.76) {
			float curl20 = smoothstep(0.46, 1.45, ahead) * smoothstep(74.40, 74.80, t) * (1.0 - smoothstep(77.45, 77.76, t));
			float ang20 = 0.419 * curl20;
			VERTEX += SIDE * (u * (cos(ang20) - 1.0));
			VERTEX.y += 0.42 * sin(ang20);
			applyRoll(VERTEX, NORMAL, u, 0.12 * sin(t * 2.8) * sin(ang20), 0.0);
		}

		// #22 (81.50-85.12s): tabby cat / purr — soft rhythmic +/-0.14m purr-wave undulation
		if (t > 81.45 && t < 85.18) {
			float e22 = smoothstep(81.45, 81.85, t) * (1.0 - smoothstep(84.78, 85.18, t)) * lockStd;
			float purr = sin(t * 9.2 - songTime * 11.5) * (0.65 + 0.35 * sin(songTime * 4.2));
			VERTEX.y += 0.14 * purr * e22;
		}

		// #24 (88.82-93.38s): real rigid 180 deg coin-flip roll slabs live in LyricRoad.gd (91.60-93.38s).

		// #25 (93.42-95.99s): AM to PM — pre-94.14s warm golden morning +5 deg vertex cant leveling to 0
		if (t > 93.42 && t < 96.00) {
			float e25 = smoothstep(93.42, 93.72, t) * (1.0 - smoothstep(95.65, 96.00, t)) * lockStd;
			float amTilt = 0.0873 * (1.0 - smoothstep(94.10, 95.25, songTime)) * e25;
			applyRoll(VERTEX, NORMAL, u, amTilt, 0.0);
		}

		// #27 (99.40-101.42s): enter the trance — subtle hypnotic breathing settling flat before E05 drop lip (101.40s)
		if (t > 99.70 && t < 101.22) {
			float e27 = smoothstep(99.70, 100.05, t) * (1.0 - smoothstep(100.85, 101.20, t)) * lockStd;
			float dist27 = max(0.0, 101.42 - t) * 9.8995;
			float pull27 = 1.0 - smoothstep(0.0, 22.0, dist27);
			float rip27 = sin(dist27 * 0.85 + songTime * 4.4);
			VERTEX.y += (-0.04 * pull27 + 0.06 * rip27 * (0.45 + 0.55 * pull27)) * e27;
			applyRoll(VERTEX, NORMAL, u, 0.035 * cos(dist27 * 0.65 + songTime * 3.4) * (0.4 + 0.6 * pull27) * e27, 0.0);
		}

		// #28 (103.64-107.28s): feel your VIBRATIONS — standing-wave soundboard micro-vibration zeroed 0.44s before feet
		if (t > 103.55 && t < 107.45) {
			float e28 = smoothstep(103.55, 103.85, t) * (1.0 - smoothstep(107.15, 107.45, t)) * smoothstep(0.44, 0.80, ahead);
			float py28 = t * 9.899495;
			VERTEX.y += 0.12 * sin(py28 * 2.4) * sin(songTime * 26.0) * (0.72 + 0.28 * beat) * e28;
		}

		// #31 (118.46-122.06s): erase FRAGMENTS — ahead mosaic tile micro-bob outside flat erase-plane zone (119.36-125.80s)
		if (t > 118.40 && t < 122.15) {
			float flatZone = smoothstep(119.24, 119.36, t);
			float e31 = smoothstep(118.40, 118.70, t) * (1.0 - smoothstep(121.85, 122.15, t)) * lockStd * (1.0 - flatZone);
			float h31 = sin(t * 14.5 + songTime * 7.2) * cos(t * 8.3 - songTime * 5.4);
			VERTEX.y += 0.16 * h31 * e31;
		}

		// #33 (131.38-133.66s): ILLEGAL ARGUMENTS — quantized high-frequency Glitch Slice lateral offsets (+/-0.42m)
		if (t > 131.25 && t < 133.75 && songTime >= 131.05) {
			float e33 = smoothstep(131.25, 131.42, t) * (1.0 - smoothstep(133.52, 133.75, t)) * smoothstep(0.44, 0.66, ahead);
			float gAct = smoothstep(131.05, 131.38, songTime);
			float sliceId = floor(t * 3.1);
			float gTick = floor(songTime * 11.0);
			float gRand = hash21(vec2(sliceId, gTick)) * 2.0 - 1.0;
			float gAmp = sign(gRand) * smoothstep(0.18, 0.62, abs(gRand));
			VERTEX += SIDE * (0.42 * gAmp * gAct * e33);
			VERTEX.y += 0.06 * gAmp * gAct * e33;
		}

		// #36 (159.01-162.72s): Eins..六 — EXECUTION! Zone B safe brief -0.08m visual elastic bounce per count
		if (t > 158.96 && t < 162.70) {
			float e36 = smoothstep(158.96, 159.10, t) * (1.0 - smoothstep(162.55, 162.70, t)) * lockSnap;
			float b36 = countBounce(t, songTime, 159.01)
				+ countBounce(t, songTime, 159.48)
				+ countBounce(t, songTime, 159.90)
				+ countBounce(t, songTime, 160.33)
				+ countBounce(t, songTime, 160.80)
				+ countBounce(t, songTime, 161.25);
			VERTEX.y += b36 * e36;
		}

		// Existing non-bridge descent into Execution loop (preserved verbatim, COLOR.g <= 0.125)
		if (t > 162.72 && t < 169.72 && COLOR.g < 0.1) {
			VERTEX.y -= 4.0 * smoothstep(1.6, 3.5, ahead) * smoothstep(162.72, 163.8, t) * (1.0 - smoothstep(168.7, 169.7, t));
		}
	}
}

void fragment() {
	float t = UV.y;
	float x = UV.x;
	float edge = UV2.x - abs(x);
	float kind = UV2.y;
	bool isFlipSlab = (t < 147.0) && (COLOR.b > 0.01);
	bool isFlipUnderside = kind > 5.5;
	bool isTopFace = (kind < 0.5) || isFlipUnderside;
	vec2 p = vec2(x, t * 9.899495);
	if (t > 38.65 && t < 51.64) { p.x = sheetX; }
	float aa = clamp(length(fwidth(p)) * 0.55, 0.008, 0.45);
	float ink = 0.0;
	float pulse = exp(-abs(t - songTime) * 5.0);
	float rim = stroke(edge - 0.105, 0.085, aa);
	float rule = stroke(edge - 0.42, 0.018, aa);
	vec3 base = vec3(0.023, 0.080, 0.119);
	vec3 pen = vec3(0.23, 0.78, 0.75);
	vec3 light = vec3(0.10, 0.96, 0.82);
	float glossy = 0.1;
	float flow = 0.0;
	vec3 waveGlow = vec3(0.0);

	if (t < 29.45) {
		float on = 1.0 - smoothstep(0.3, 1.45, t - songTime);
		vec2 q = mod(p + 1.5, 3.0) - 1.5;
		if (t < 3.93) {
			ink = grid(p, 3.0, 0.016, aa) * 0.18 + stroke(length(q) - 0.24, 0.026, aa) * 0.45;
			ink += stroke(abs(x) - 1.65, 0.032, aa) * (0.22 + on * 0.32);
			// #1 (0.23-1.81s): central circuit busbar & electromagnetic power-on surge wave
			if (t < 1.92) {
				float seg1 = 1.0 - smoothstep(1.72, 1.92, t);
				float busLine = stroke(x, 0.09, aa) + 0.55 * stroke(abs(x) - 0.28, 0.024, aa);
				float busVia = circle(vec2(x, mod(p.y, 1.8) - 0.9), 0.16, aa) * 0.85;
				float busMask = clamp(busLine + busVia, 0.0, 1.0) * seg1;
				float busLit = 0.0;
				float surgeFront = 0.0;
				if (switchAt >= 0.0) {
					float age1 = songTime - switchAt - max(0.0, t - 0.30) * 0.34;
					busLit = smoothstep(0.0, 0.20, age1);
					surgeFront = gauss(age1 - 0.08, 0.10) * step(-0.08, age1);
				}
				ink += busMask * mix(0.16, 0.95, busLit);
				pen = mix(pen, vec3(0.38, 1.0, 0.94), busMask * busLit);
				base += vec3(0.08, 0.32, 0.36) * surgeFront * seg1;
				light = mix(light, vec3(0.65, 1.0, 0.98), surgeFront * seg1 * 0.7);
				flow += (busMask * busLit * 0.45 + surgeFront * 1.15) * seg1;
				waveGlow += (vec3(0.14, 0.92, 0.88) * busMask * busLit * 0.48 + vec3(0.45, 1.0, 0.96) * surgeFront * 0.65) * seg1;
			}
		} else if (t < 11.22) {
			base = vec3(0.024, 0.125, 0.136);
			ink = grid(p, 3.0, 0.025, aa) * 0.23 + circle(q, 0.105, aa) * 0.70;
			ink += stroke(max(abs(q.x), abs(q.y)) - 1.28, 0.016, aa) * 0.12;
			// #4 (5.52-7.50s): OBJECT CREATION bright wireframe extrusion glow
			if (t > 5.42 && t < 7.56) {
				float wire4 = smoothstep(1.30, 2.35, t - songTime)
					* smoothstep(5.42, 5.75, t)
					* (1.0 - smoothstep(7.32, 7.56, t));
				float wfGrid = grid(p, 1.0, 0.022, aa) * 0.55 + stroke(abs(edge), 0.14, aa) * 1.10;
				base *= mix(1.0, 0.42, wire4);
				ink = mix(ink, clamp(ink + wfGrid, 0.0, 1.0), wire4);
				pen = mix(pen, vec3(0.42, 1.0, 0.96), wire4);
				light = mix(light, vec3(0.55, 1.0, 0.98), wire4 * 0.8);
				flow += wire4 * (0.40 + wfGrid * 0.85);
				waveGlow += vec3(0.26, 0.98, 0.94) * wire4 * (0.14 + wfGrid * 0.58);
			}
			// #5 (7.56-11.16s): NO-SPOILER double-sided 180 deg split-flap parameter rows (8.40-11.16s) + lead-in (7.54-8.40s)
			if (t >= 7.54) {
				float filled5 = 0.0;
				float flipFlash5 = 0.0;
				if (isFlipSlab) {
					// Rigid double-sided 180 deg flip slabs: Face B (kind=6, pre-flip) = empty dark grid, Face A (kind=0, post-flip) = filled bright porcelain!
					filled5 = isFlipUnderside ? 0.0 : 1.0;
					float rowIdx5 = clamp(floor(COLOR.b * 16.0), 0.0, 5.0);
					float rowEnd5 = 7.06 + rowIdx5 * 0.46;
					flipFlash5 = gauss(songTime - rowEnd5, 0.14) * (isFlipUnderside ? 0.45 : 1.0);
				} else {
					float act5 = smoothstep(6.62, 6.66, songTime);
					float waveT5 = dataWaveTime(songTime);
					float cellCenterT = (floor((p.y + 1.5) / 3.0) * 3.0) / 9.899495;
					float colStagger = abs(floor((p.x + 1.5) / 3.0)) * 0.045;
					filled5 = act5 * (1.0 - smoothstep(waveT5 - 0.06, waveT5 + 0.06, cellCenterT + colStagger));
					flipFlash5 = act5 * gauss(t - waveT5, 0.18);
				}
				float dataBars = stroke(abs(q.y) - 0.52, 0.06, aa) * step(abs(q.x), 0.78) * 0.45
					+ circle(q, 0.20, aa) * 0.55;
				vec3 emptyBase = vec3(0.024, 0.125, 0.136);
				vec3 emptyPen = vec3(0.20, 0.72, 0.74);
				vec3 fullBase = vec3(0.58, 0.78, 0.76);
				vec3 fullPen = vec3(0.022, 0.18, 0.155);
				base = mix(emptyBase, fullBase, filled5);
				pen = mix(emptyPen, fullPen, filled5);
				ink = mix(ink * 0.85, clamp(ink + dataBars, 0.0, 1.0), filled5);
				base = mix(base, vec3(0.74, 1.0, 0.96), flipFlash5 * 0.55);
				light = mix(light, vec3(0.75, 1.0, 0.96), flipFlash5 * 0.85);
				flow += flipFlash5 * 1.10;
				waveGlow += vec3(0.48, 1.0, 0.94) * flipFlash5 * 0.62;
			}
		} else {
			// #6 (11.22-14.05s): progressive grid refinement from coarse sketch to dense simulation matrix
			float simDense = t < 14.05 ? (1.0 - smoothstep(1.48, 2.75, t - songTime)) : 1.0;
			ink = grid(p, 4.2, 0.035, aa) * 0.28 + grid(p, 1.05, 0.009, aa) * mix(0.03, 0.14, simDense);
			base = mix(base, vec3(0.10, 0.23, 0.36), smoothstep(23.5, 29.3, t));
		}
		base *= 0.54 + on * 0.46;
		flow += on * 0.24;
	} else if (t < 44.52) {
		base = vec3(0.64, 0.79, 0.85);
		pen = vec3(0.028, 0.16, 0.35);
		light = vec3(0.025, 0.39, 0.62);
		if (t < 37.46) {
			ink = grid(p, 1.0, 0.014, aa) * 0.18 + grid(p, 5.0, 0.019, aa) * 0.23;
		}
		// #8 (29.45-33.48s): Calm minimalist architectural drafting canvas for Database flying 3D points & 0D->3D Dimension
		if (t < 33.48) {
			float entryCalm = smoothstep(29.40, 29.88, t);
			float exitSeam = smoothstep(33.05, 33.48, t);
			float dimBuild = smoothstep(31.35, 32.60, t) * smoothstep(31.25, 32.35, songTime);
			vec3 entrySlate = vec3(0.56, 0.72, 0.81);
			vec3 paperCalm = vec3(0.67, 0.81, 0.87);
			base = mix(mix(entrySlate, paperCalm, entryCalm), base, exitSeam);
			float majorRule = grid(p, 5.0, 0.016, aa);
			float minorRule = grid(p, 1.0, 0.012, aa);
			vec2 crossCell = mod(p + 2.5, 5.0) - 2.5;
			float crossTick = max(
				stroke(crossCell.x, 0.016, aa) * (1.0 - smoothstep(0.14, 0.20, abs(crossCell.y))),
				stroke(crossCell.y, 0.016, aa) * (1.0 - smoothstep(0.14, 0.20, abs(crossCell.x)))
			);
			float minorWeight = mix(0.035, 0.16, max(dimBuild, exitSeam));
			float centerSpine = stroke(x, 0.020, aa) * mix(0.08, 0.34, dimBuild);
			float scanFront = smoothstep(31.35, 33.46, songTime);
			float scanT = mix(31.25, 33.48, scanFront);
			float scanBand = exp(-pow((t - scanT) / 0.16, 2.0)) * smoothstep(31.30, 31.65, songTime) * (1.0 - smoothstep(33.42, 33.58, songTime));
			ink = majorRule * 0.16 + minorRule * minorWeight + crossTick * 0.20 + centerSpine + scanBand * 0.28;
			flow += scanBand * 0.38;
			waveGlow += vec3(0.16, 0.78, 0.96) * (scanBand * 0.26 + centerSpine * dimBuild * 0.10);
		}
		if (t > 33.4 && t < 37.29) {
			ink += stroke(x, 0.025, aa) * 0.5 + step(edge, 0.78) * stroke(mod(p.y, 0.75) - 0.36, 0.025, aa) * 0.46;
		}
		// #10 & #11 (37.22-44.52s): Unified glossy dark-indigo water-ripple sine wave (matches from AC seamlessly) -> 760ms LIMITATIONS freeze (43.62-44.38s) + 180ms crimson laser slam!
		if (t > 37.18) {
			float waterMix = smoothstep(37.18, 37.46, t);
			float wTime = songTime;
			if (songTime >= 43.56 && songTime < 44.52) {
				float bU = clamp((songTime - 43.56) / 0.06, 0.0, 1.0);
				float frozenT = 43.56 + 0.03 * (2.0 * bU - bU * bU);
				wTime = mix(frozenT, songTime, smoothstep(44.38, 44.52, songTime));
			}
			float freezeAmt = smoothstep(43.56, 43.62, songTime) * (1.0 - smoothstep(44.38, 44.52, songTime));
			float limSnap = smoothstep(43.59, 43.65, songTime);
			float limImpact = exp(-pow((songTime - 43.65) / 0.11, 2.0)) * smoothstep(43.56, 43.62, songTime);
			float limZone = smoothstep(40.90, 41.55, t) * (1.0 - smoothstep(44.38, 44.52, t));
			vec3 waterBase = vec3(0.006, 0.027, 0.06);
			vec3 limBaseTint = mix(waterBase, vec3(0.016, 0.010, 0.028), limSnap * limZone * 0.65);
			base = mix(base, limBaseTint, waterMix);
			pen = mix(pen, vec3(0.23, 0.78, 0.75), waterMix);
			glossy = mix(glossy, 0.70, waterMix);
			// Flat E02 takeoff deck (37.18-38.92s) keeps subtle UV water-ripple shimmer while VERTEX stays flat
			float wPhase = t * 7.4 - wTime * 5.6;
			float wSin = sin(wPhase);
			float wCos = cos(wPhase);
			vec2 pWater = p;
			if (t < 38.95) {
				float flatMask = smoothstep(37.22, 37.55, t) * (1.0 - smoothstep(38.65, 38.95, t));
				pWater.x += 0.30 * wSin * flatMask;
			}
			float wGrid = grid(pWater, 1.0, 0.012, aa) * 0.075 + grid(pWater, 5.0, 0.026, aa) * 0.085;
			ink = mix(ink, wGrid, waterMix);

			float wPol = 0.5 + 0.5 * (x >= 0.0 ? wSin : -wSin);
			vec3 sineLight = mix(vec3(1.0, 0.54, 0.08), vec3(0.04, 0.92, 1.0), wPol);
			vec3 limRed = mix(vec3(1.0, 0.05, 0.09), vec3(1.0, 0.72, 0.76), limImpact * 0.55);
			vec3 waterLight = mix(sineLight, limRed, limSnap * limZone);
			light = mix(light, waterLight, waterMix);

			// Clean single liquid sine filament + subtle harmonic whisper matching from AC's acTrace seamlessly
			float mainWave = stroke(x - wSin * 1.35, 0.065, aa);
			float echoWave = stroke(x - wCos * 1.48, 0.022, aa) * 0.22 * (1.0 - smoothstep(43.95, 44.50, t));
			float waveTrace = clamp(mainWave + echoWave, 0.0, 1.0);

			// Explosive 180ms inward crimson laser slam (43.48-43.66s) + tight rail rim lock pulse (zero full-floor washout!)
			float slamRaw = clamp((songTime - 43.48) / 0.18, 0.0, 1.0);
			float slamU = 1.0 - pow(1.0 - slamRaw, 3.0);
			float slamActive = smoothstep(43.46, 43.49, songTime) * (1.0 - smoothstep(43.82, 44.32, songTime)) * limZone;
			float slamEdge = mix(8.5, 0.0, slamU);
			float slamLaser = stroke(abs(x) - (UV2.x + slamEdge), 0.18, aa) * slamActive;
			float rimLock = stroke(edge, 0.22, aa) * limSnap * limZone * (0.60 + limImpact * 1.35);

			vec3 traceCol = mix(waterLight, vec3(1.0, 0.24, 0.32), limSnap * limZone * 0.65);
			ink = clamp(ink + (waveTrace * 0.58 + slamLaser * 0.92) * waterMix, 0.0, 1.0);
			pen = mix(pen, mix(traceCol, vec3(1.0, 0.72, 0.78), clamp(slamLaser, 0.0, 1.0)), clamp(waveTrace + slamLaser, 0.0, 1.0) * waterMix);
			float ripplePhase = sin(wTime * 5.4) * 3.8;
			float rippleFlow = pow(max(0.0, cos(p.y * 1.28 - ripplePhase)), 10.0) * (1.0 - freezeAmt * 0.95);
			flow += (rippleFlow + waveTrace * 0.45 + slamLaser * 1.55 + rimLock * 1.25) * waterMix;
			waveGlow += (traceCol * waveTrace * 0.52 + vec3(1.0, 0.12, 0.18) * (slamLaser * 1.10 + rimLock * 0.85)) * waterMix;
		}
		// #9 (33.48-38.25s): Compass-drawn progressive blueprint floor reveal (synced to CompassArcCorridor DRAW_LEAD=1.00)
		if (t > 33.48 && t < 38.30 && songTime < 37.20) {
			float cDraw = clamp(songTime + 1.00, 33.48, 37.22);
			float sUnroll = smoothstep(36.22, 36.74, songTime);
			float circleFront = mix(cDraw, 38.34, sUnroll);
			float edgeNorm = clamp(abs(x) / max(UV2.x, 0.5), 0.0, 1.0);
			float curveMask = smoothstep(33.48, 33.62, circleFront) * (1.0 - smoothstep(38.10, 38.28, circleFront));
			float revealEdgeT = circleFront - (1.0 - edgeNorm * edgeNorm) * 0.065 * curveMask;
			if (t > revealEdgeT) {
				discard;
			}
			float waveActive = smoothstep(33.49, 33.58, circleFront) * (1.0 - smoothstep(38.26, 38.34, circleFront));
			float dFront = max(0.0, revealEdgeT - t);
			if (waveActive > 0.001 && dFront < 0.28) {
				float sideMix = smoothstep(-0.85, 0.85, x / max(UV2.x, 0.5));
				float sineShift = smoothstep(36.85, 37.28, circleFront);
				vec3 nibSpanCol = mix(vec3(0.98, 0.38, 0.30), vec3(0.16, 0.84, 1.0), sideMix);
				vec3 circleBeamTint = mix(nibSpanCol, vec3(0.20, 0.90, 1.0), sineShift);
				float leadBeam = exp(-pow(dFront / 0.026, 2.0)) * waveActive;
				float devBand = (1.0 - smoothstep(0.018, 0.24, dFront)) * waveActive;
				float devGrid = clamp(grid(p, 1.0, 0.024, aa) * 0.98 + stroke(x, 0.042, aa) * 0.95, 0.0, 1.0);
				vec3 goldSpark = vec3(1.0, 0.86, 0.50);
				vec3 beamCol = mix(circleBeamTint, goldSpark, clamp(leadBeam * 0.45 + edgeNorm * edgeNorm * 0.35 * (1.0 - sineShift), 0.0, 1.0));
				base = mix(base, vec3(0.032, 0.145, 0.305), devBand * 0.92);
				base = mix(base, beamCol, leadBeam * 0.86);
				ink = clamp(ink + devGrid * devBand * 0.84, 0.0, 1.0);
				pen = mix(pen, mix(circleBeamTint, goldSpark, 0.28), devBand * 0.88);
				light = mix(light, beamCol, clamp(leadBeam * 0.92 + devBand * 0.52, 0.0, 1.0));
				flow += (leadBeam * 1.65 + devBand * devGrid * 0.72);
				waveGlow += beamCol * (leadBeam * 1.45) + circleBeamTint * (devBand * (0.28 + devGrid * 0.62));
			}
		}
	} else if (t < 51.72) {
		base = vec3(0.006, 0.027, 0.06);
		glossy = 0.7;
		// #12 (44.55-48.85s): HERO bold amplified AC polarity & braided sine -> blazing cyan Rectification Snap at 47.04s -> razor-straight DC!
		// Syncs momentarily with LIMITATIONS freeze only while songTime < 44.52s (100% untouched inside Zone A >= 44.52s).
		float acTimeF = songTime;
		if (songTime >= 43.56 && songTime < 44.52) {
			float abUF = clamp((songTime - 43.56) / 0.06, 0.0, 1.0);
			float frozenTF = 43.56 + 0.03 * (2.0 * abUF - abUF * abUF);
			acTimeF = mix(frozenTF, songTime, smoothstep(44.38, 44.52, songTime));
		}
		float dcAct = smoothstep(47.03, 47.05, songTime);
		float dcFront = 47.04 + max(0.0, songTime - 47.04) * 7.2;
		float dcMix = dcAct * (1.0 - smoothstep(dcFront - 0.16, dcFront + 0.16, t));
		float dcWaveFlash = dcAct * gauss(t - dcFront, 0.11) * (1.0 - smoothstep(48.50, 48.85, t));
		float dcLaserCore = dcAct * gauss(t - dcFront, 0.032) * (1.0 - smoothstep(48.50, 48.85, t));
		float acZone = 1.0 - smoothstep(48.45, 48.85, t);
		float acWaveF = sin(t * 7.4 - acTimeF * 5.6);
		float acLive = (1.0 - dcMix) * acZone;
		vec2 pAC = vec2(p.x + 0.58 * acWaveF * acLive * smoothstep(44.52, 44.95, t), p.y);
		ink = (grid(pAC, 1.0, 0.012, aa) * 0.075 + grid(pAC, 5.0, 0.026, aa) * 0.085) * (1.0 - smoothstep(48.40, 49.10, t));
		float pol = 0.5 + 0.5 * sin(t * 7.4 - acTimeF * 5.6 + (x >= 0.0 ? 0.0 : PI));
		vec3 acLight = mix(vec3(1.0, 0.56, 0.06), vec3(0.02, 0.94, 1.0), pol);
		vec3 acMirrorCol = mix(vec3(0.02, 0.94, 1.0), vec3(1.0, 0.56, 0.06), pol);
		vec3 dcLight = x < 0.0 ? vec3(0.03, 0.92, 1.0) : vec3(0.10, 0.96, 0.66);
		light = mix(dcLight, mix(acLight, dcLight, dcMix), acZone);
		// Bold wall-to-wall braided AC sine filaments vs razor-straight triple-rail DC busbar
		float acAmpX = min(max(UV2.x - 0.18, 1.35), 2.22);
		float acMain = stroke(x - acWaveF * acAmpX, 0.092, aa);
		float acMirror = stroke(x + acWaveF * (acAmpX * 0.84), 0.044, aa) * 0.54;
		float acTrace = clamp(acMain + acMirror, 0.0, 1.0) * acLive;
		vec3 acTraceCol = mix(acLight, acMirrorCol, clamp(acMirror * (1.0 - acMain), 0.0, 1.0));
		float dcBus = (stroke(x, 0.085, aa) * 0.82 + stroke(abs(x) - 0.42, 0.026, aa) * 0.48 + stroke(abs(x) - 1.18, 0.018, aa) * 0.24) * dcMix * acZone;
		ink += acTrace * 0.72 + dcBus * 0.78;
		pen = mix(pen, mix(acTraceCol, vec3(0.18, 0.96, 0.94), dcMix), clamp(acTrace + dcBus, 0.0, 1.0));
		float phase = mix(sin(acTimeF * 5.4) * 3.8, songTime * 8.5, mix(dcMix, 1.0, 1.0 - acZone));
		flow = pow(max(0.0, cos(p.y * 1.28 - phase)), 10.0) + dcWaveFlash * 1.25 + dcLaserCore * 0.85 + (acTrace * 0.62 + dcBus * 0.45);
		light = mix(light, vec3(0.68, 1.0, 1.0), clamp(dcWaveFlash * 0.65 + dcLaserCore * 0.55, 0.0, 1.0));
		base += vec3(0.03, 0.16, 0.22) * dcWaveFlash;
		waveGlow += acTraceCol * acTrace * 0.74 + vec3(0.12, 0.96, 0.86) * dcBus * 0.52 + vec3(0.16, 0.92, 1.0) * dcWaveFlash * 0.42 + vec3(0.55, 1.0, 1.0) * dcLaserCore * 0.55;

		// #13a (47.82-49.50s): blind my vision — ahead surface darkens to stealth black leaving bright edge rails
		float blindEnv = smoothstep(48.18, 48.45, t) * (1.0 - smoothstep(49.45, 49.82, t));
		float blindOn = smoothstep(47.82, 48.30, songTime) * smoothstep(0.45, 0.95, t - songTime);
		float blindDark = blindEnv * blindOn;
		base *= mix(1.0, 0.06, blindDark);
		ink *= mix(1.0, 0.08, blindDark);
		waveGlow *= mix(1.0, 0.06, blindDark);
		flow += blindDark * 0.35 * rim;

		// #13b (49.79-51.42s): Dizzy so dizzy — hypnotic spiral-stripe shimmer untwisting ahead
		if (t > 49.65) {
			float dEnv = smoothstep(49.65, 49.90, t) * (1.0 - smoothstep(51.35, 51.65, t));
			float dAhead = smoothstep(0.42, 0.92, t - songTime) * dEnv;
			float spiralBand = stroke(sin(p.y * 0.9 + x * 0.65 - songTime * 4.5), 0.12, aa);
			ink += spiralBand * 0.34 * dAhead;
			flow += spiralBand * 0.28 * dAhead;
		}
	} else if (t < 57.35) {
		// #14 (51.72-56.92s): NO-SPOILER AD cool glass-steel blueprint -> 5 rigid 180 deg backward pitch-flip tablets (54.92-56.92s) -> BC classical carved stone!
		float bcMix = 0.0;
		float bcFlash = 0.0;
		if (isFlipSlab) {
			bcMix = isFlipUnderside ? 0.0 : 1.0;
			float tabIdx = clamp(floor(COLOR.b * 16.0), 0.0, 4.0);
			float tabMid = 54.25 + tabIdx * 0.30;
			bcFlash = gauss(songTime - tabMid, 0.20) * 0.72;
		} else if (t >= 56.92) {
			bcMix = smoothstep(55.35, 55.70, songTime);
			bcFlash = gauss(songTime - 55.55, 0.16) * 0.65;
		} else {
			bcMix = 0.0;
			bcFlash = stroke(t - 54.88, 0.06, 0.04) * smoothstep(53.95, 54.10, songTime) * (1.0 - smoothstep(54.80, 55.20, songTime)) * 0.85;
		}

		vec3 adBase = vec3(0.08, 0.17, 0.27);
		vec3 adPen = vec3(0.38, 0.84, 0.96);
		vec3 adLight = vec3(0.22, 0.90, 1.0);
		float adInk = grid(p, 1.0, 0.015, aa) * 0.24 + grid(p, 4.0, 0.028, aa) * 0.38;

		float stoneGrain = 0.94 + 0.06 * sin(p.x * 2.1 + sin(p.y * 0.9)) * cos(p.y * 1.4);
		vec3 bcBase = vec3(0.82, 0.68, 0.46) * stoneGrain;
		vec3 bcPen = vec3(0.23, 0.062, 0.058);
		vec3 bcLight = vec3(0.74, 0.28, 0.15);
		float tick = stroke(mod(p.y, 0.85) - 0.425, 0.023, aa);
		float ashlar = stroke(mod(p.x + floor(p.y / 2.125) * 1.4, 2.8) - 1.4, 0.020, aa) * 0.14;
		float bcInk = step(edge, 0.93) * tick * 0.83 + stroke(mod(p.y, 4.25) - 2.125, 0.023, aa) * 0.28 + ashlar;

		base = mix(adBase, bcBase, bcMix);
		pen = mix(adPen, bcPen, bcMix);
		light = mix(adLight, bcLight, bcMix);
		ink = mix(adInk, bcInk, bcMix);
		glossy = mix(0.72, 0.12, bcMix);
		base = mix(base, vec3(1.0, 0.84, 0.36), bcFlash * 0.50);
		light = mix(light, vec3(1.0, 0.88, 0.42), bcFlash);
		flow += bcFlash * 1.05;
		waveGlow += vec3(1.0, 0.80, 0.32) * bcFlash * 0.58;
	} else if (t < 74.4) {
		base = vec3(0.085, 0.048, 0.175);
		pen = vec3(0.60, 0.35, 0.93);
		light = x > 0.0 ? vec3(0.30, 0.90, 1.0) : vec3(1.00, 0.44, 0.68);
		if (t < 63.0) {
			ink = stroke(mod(p.y, 2.28) - 1.14, 0.018, aa) * 0.3 * step(edge, 1.08);
		} else if (t < 66.75) {
			// #17 (62.72-66.62s): SATISFACTION — expanding radial wave crest with violet-gold sheen
			float r = length(vec2(x, (t - 65.85) * 9.8995));
			float ring = stroke(mod(r - songTime * 2.4, 2.5) - 1.25, 0.032, aa);
			float crest17 = 0.5 + 0.5 * cos((t - songTime) * 5.2 - songTime * 3.0);
			float sheen = crest17 * crest17;
			ink = ring * (0.36 + 0.30 * sheen);
			pen = mix(vec3(0.74, 0.42, 0.98), vec3(1.0, 0.82, 0.38), sheen);
			base += vec3(0.10, 0.05, 0.14) * sheen;
			light = mix(light, vec3(1.0, 0.84, 0.40), sheen * 0.55);
			flow += (ring * 0.35 + sheen * 0.28);
			waveGlow += mix(vec3(0.65, 0.30, 0.98), vec3(1.0, 0.80, 0.34), sheen) * (ring * 0.28 + sheen * 0.16);
			glossy = 0.66;
		} else if (t < 70.05) {
			// #18 (66.76-70.04s): happy rose-violet -> crimson guillotine crack wavefront at 68.60s!
			vec3 happyBase = vec3(0.115, 0.055, 0.195);
			vec3 happyPen = vec3(0.72, 0.42, 0.95);
			vec3 happyLight = x > 0.0 ? vec3(0.36, 0.92, 1.0) : vec3(1.0, 0.48, 0.72);
			float rH = length(vec2(x, (t - 67.60) * 9.8995));
			float happyInk = stroke(mod(rH - songTime * 1.8, 2.5) - 1.25, 0.025, aa) * 0.28;

			float gAct = smoothstep(68.58, 68.64, songTime);
			float gFront = 68.45 + max(0.0, songTime - 68.60) * 5.5;
			float execSplit = gAct * smoothstep(68.40, 68.52, t) * (1.0 - smoothstep(gFront - 0.16, gFront + 0.16, t));
			float gFlash = gAct * gauss(t - gFront, 0.16) * smoothstep(68.38, 68.52, t);
			float slitCrack = stroke(t - 69.04, 0.032, 0.014) + stroke(x + sin(p.y * 3.2) * 0.18, 0.05, aa) * 0.85;
			float execInk = clamp(stroke(abs(t - 69.2) - 0.70, 0.005, 0.01) + slitCrack, 0.0, 1.0);

			base = mix(happyBase, vec3(0.047, 0.060, 0.095), execSplit);
			pen = mix(happyPen, vec3(1.0, 0.10, 0.16), execSplit);
			light = mix(happyLight, vec3(1.0, 0.06, 0.095), execSplit);
			ink = mix(happyInk, execInk, execSplit);
			flow += gFlash * 1.45 + slitCrack * execSplit * 0.65;
			waveGlow += vec3(1.0, 0.08, 0.14) * (gFlash * 0.85 + slitCrack * execSplit * 0.55);
		} else {
			float r = length(vec2(x, (t - 65.85) * 9.8995));
			ink = stroke(mod(r - songTime * 2.0, 2.5) - 1.25, 0.025, aa) * 0.32;
		}
		glossy = max(glossy, 0.48);
	} else if (t < 88.73) {
		base = vec3(0.19, 0.42, 0.19);
		pen = vec3(0.81, 0.94, 0.40);
		light = vec3(0.95, 0.76, 0.27);
		ink = 0.15 * stroke(mod(p.y - abs(x) * 0.66, 2.45) - 1.22, 0.04, aa) + 0.28 * stroke(x, 0.055, aa);
		// #20 (74.39-77.78s): leaf curl shading + bright green nutrient vein flow
		if (t < 77.72) {
			float curl20 = smoothstep(0.46, 1.45, t - songTime) * smoothstep(74.40, 74.80, t) * (1.0 - smoothstep(77.45, 77.72, t));
			float uNorm = clamp(abs(x) / max(UV2.x, 0.5), 0.0, 1.0);
			// Curled leaf edge catches lighter canopy highlight while midrib cups into deeper shade
			base *= mix(1.0, 0.78 + 0.42 * uNorm * uNorm, curl20);
			float veinPulse = stroke(mod(p.y - abs(x) * 0.66 - songTime * 3.8, 2.45) - 1.22, 0.075, aa);
			float midPulse = stroke(x, 0.085, aa) * (0.55 + 0.45 * sin(p.y * 1.6 - songTime * 6.0));
			float nutFlow = clamp(veinPulse * 0.65 + midPulse * 0.55, 0.0, 1.0) * (1.0 - 0.5 * curl20);
			ink += nutFlow * 0.42;
			pen = mix(pen, vec3(0.56, 1.0, 0.42), nutFlow);
			flow += nutFlow * 0.45;
			waveGlow += vec3(0.38, 0.95, 0.32) * nutFlow * 0.28;
		}
		if (t >= 77.72 && t < 78.0) {
			base = vec3(0.91, 0.87, 0.75);
			ink = 0.0;
		} else if (t >= 78.0 && t < 80.9) {
			vec2 d = vec2(x + 1.28, (t - 78.48) * 9.8995);
			vec2 second = vec2(x - 1.28, (t - 79.34) * 9.8995);
			bool onTop = length(second) < 5.97 && t >= 78.8;
			if (onTop) { d = second; }
			base = mix(vec3(0.81, 0.109, 0.052), vec3(0.56, 0.025, 0.029), 1.0 - smoothstep(0.03, 0.55, edge));
			light = vec3(0.99, 0.38, 0.10);
			pen = vec3(1.0, 0.64, 0.21);
			float ang = atan(d.y, d.x + 0.0001);
			vec2 pod = vec2(length(d) - 3.6, mod(ang + 0.7854, 1.5708) * 3.3 - 2.59);
			ink = 0.38 * circle(pod * vec2(1.0, 0.8), 1.56, aa);
			for (int n = 0; n < 6; n++) {
				float m = float(n) * 1.0472;
				ink += circle((pod - vec2(cos(m), 1.25 * sin(m))) * vec2(1.0, 1.6), 0.21, aa);
			}
			float skin = smoothstep(5.35, 5.88, length(d));
			if (onTop) { base *= vec3(1.19, 1.46, 1.16); }
			else { base *= 0.72 + 0.28 * smoothstep(5.95, 6.47, length(second)); }
			base *= 1.0 - 0.54 * skin;
			if (length(d) > 5.97) {
				base = vec3(0.91, 0.87, 0.75);
				ink = 0.23 * stroke(length(d) - 6.26, 0.08, aa);
			}
			if (t > 79.68) {
				vec2 cells = fract(p * 0.65) - 0.5;
				float stain = circle(cells, 0.29, aa) * (1.0 - smoothstep(-0.06, 0.16, songTime - t));
				base = mix(base, vec3(0.038, 0.019, 0.061), 0.94 * stain);
			}
		} else if (t > 80.9) {
			base = mix(vec3(0.72, 0.49, 0.31), vec3(0.81, 0.77, 0.54), smoothstep(84.8, 87.2, t));
			pen = vec3(0.31, 0.12, 0.14);
			ink = grid(vec2(p.x + p.y, p.y - p.x), 2.3, 0.05, aa) * 0.15;
			// #22 (81.50-85.12s): cozy tabby purr wave shimmer
			if (t > 81.45 && t < 85.18) {
				float purrS = (0.5 + 0.5 * sin(t * 9.2 - songTime * 11.5)) * smoothstep(81.45, 81.85, t) * (1.0 - smoothstep(84.78, 85.18, t));
				base *= 0.96 + 0.08 * purrS;
			}
			float soft = smoothstep(84.94, 86.4, t);
			base = mix(base, vec3(0.92, 0.91, 0.89) + 0.055 * sin(p.x * 1.6 + cos(p.y * 0.7)) * cos(p.y), soft);
			ink *= 1.0 - soft;
		}
	} else if (t < 103.5) {
		if (t < 93.39) {
			// #24 (88.82-93.38s): Clean F approach -> 4 genuinely two-sided 180 deg flip slabs (91.60-93.38s):
			// Side A (initial top face before flip, isFlipUnderside) = vivid rose PINK; Side B (flipped up on "to M") = crisp sapphire BLUE (zero beige/gray underside).
			float fmFlip = 0.0;
			float fmFlash = 0.0;
			if (isFlipSlab) {
				fmFlip = isFlipUnderside ? 0.0 : 1.0;
				float fmIdx = clamp(floor(COLOR.b * 16.0), 0.0, 3.0);
				float fmMid = 90.95 + fmIdx * 0.38;
				fmFlash = gauss(songTime - fmMid, 0.18) * 0.45;
			} else {
				fmFlip = 0.0;
				fmFlash = stroke(t - 91.56, 0.06, 0.04) * smoothstep(90.68, 90.82, songTime) * (1.0 - smoothstep(91.55, 91.95, songTime)) * 0.45;
			}

			vec3 fBase = isFlipSlab ? vec3(0.90, 0.34, 0.56) : vec3(0.92, 0.78, 0.80);
			vec3 fPen = isFlipSlab ? vec3(1.00, 0.84, 0.91) : vec3(0.72, 0.28, 0.44);
			vec3 fLight = isFlipSlab ? vec3(1.00, 0.52, 0.72) : vec3(1.00, 0.62, 0.72);
			// Clean flowing rose-gold silk waves on F corridor / initial pink flip-slab face
			float fInk = stroke(sin(p.y * 0.85) * 1.35 - abs(x) + 2.15, 0.052, aa) * 0.34
				+ stroke(sin(p.y * 0.85 + 1.57) * 0.90 - abs(x) + 1.55, 0.032, aa) * 0.22
				+ stroke(abs(x) - 1.55, 0.022, aa) * 0.16;

			vec3 mBase = vec3(0.14, 0.42, 0.84);
			vec3 mPen = vec3(0.76, 0.95, 1.00);
			vec3 mLight = vec3(0.38, 0.84, 1.00);
			// Forward-pointing ice-cyan chevrons + crisp geometric grid on flipped blue M face
			float mChev = stroke(mod(p.y - abs(x) * 1.15 - songTime * 2.8, 2.6) - 1.3, 0.042, aa) * 0.50;
			float mSpine = stroke(x, 0.052, aa) * smoothstep(91.45, 92.20, t) * 0.38;
			float mInk = grid(p, 2.0, 0.024, aa) * 0.28 + mChev + mSpine;

			base = mix(fBase, mBase, fmFlip);
			pen = mix(fPen, mPen, fmFlip);
			light = mix(fLight, mLight, fmFlip);
			ink = mix(fInk, mInk, fmFlip);
			glossy = mix(0.22, 0.38, fmFlip);
			vec3 selfTint = mix(vec3(1.00, 0.56, 0.76), vec3(0.42, 0.88, 1.00), fmFlip);
			light = mix(light, selfTint, fmFlash * 0.45);
			flow += fmFlash * 0.40;
			waveGlow += selfTint * (fmFlash * 0.22 + (isFlipSlab ? 0.05 : 0.0));
		} else if (t < 99.4) {
			// #25 (92.11-95.99s): AM golden morning -> sharp AM-to-PM shadow terminator (94.14-95.50s) -> starry midnight indigo!
			float pmProg = smoothstep(94.14, 95.50, songTime);
			float termPos = mix(-13.5, 13.5, pmProg);
			float sweepCoord = x + (t - 94.72) * 3.5;
			float nightMask = smoothstep(94.12, 94.18, songTime) * (1.0 - smoothstep(termPos - 1.15, termPos + 1.15, sweepCoord));
			float duskRim = smoothstep(94.12, 94.18, songTime) * (1.0 - smoothstep(95.48, 95.62, songTime)) * gauss(sweepCoord - termPos, 1.15);

			vec3 amBase = vec3(0.76, 0.56, 0.30);
			vec3 pmBase = vec3(0.032, 0.058, 0.175);
			base = mix(amBase, pmBase, nightMask);
			base = mix(base, vec3(0.95, 0.42, 0.18), duskRim * 0.55);
			pen = mix(vec3(0.98, 0.78, 0.40), vec3(0.76, 0.84, 1.0), nightMask);
			light = mix(vec3(1.0, 0.74, 0.34), vec3(0.58, 0.76, 1.0), nightMask);
			light = mix(light, vec3(1.0, 0.48, 0.20), duskRim);

			vec2 d = vec2(x + 3.95, (t - 94.72) * 9.899495 - 0.10);
			float rDial = length(d);
			float dialMask = 1.0 - smoothstep(9.85, 10.55, rDial);
			float phiDial = atan(d.x, d.y + 0.0001);
			// 100% concentric horological dial rings aligned with outer watch bezel (8.90..9.80m), Roman chapter ring (5.35..6.90m), minute railway (5.00..5.28m) & spindle
			float rings = stroke(rDial - 8.86, 0.062, aa) * 0.94
				+ stroke(rDial - 7.90, 0.022, aa) * 0.34
				+ stroke(rDial - 6.96, 0.058, aa) * 0.96
				+ stroke(rDial - 5.34, 0.048, aa) * 0.95
				+ stroke(rDial - 5.26, 0.022, aa) * 0.65
				+ stroke(rDial - 4.98, 0.022, aa) * 0.65
				+ stroke(rDial - 1.28, 0.055, aa) * 0.80;
			float minTrack = step(abs(rDial - 5.12), 0.13) * stroke(sin(phiDial * 30.0), 0.14, aa) * 0.72;
			float hrTrack = step(abs(rDial - 5.12), 0.16) * stroke(sin(phiDial * 6.0), 0.08, aa) * 0.85;
			float rays = smoothstep(1.28, 1.58, rDial) * (1.0 - smoothstep(4.86, 5.02, rDial)) * stroke(sin(phiDial * 6.0), 0.025, aa) * 0.22;
			// MV Tribute: glowing center progress arc visible through the open 3D hollow ring hole (r <= 0.48m)
			float pPhi = mvPointerPhi(songTime);
			float phiPos = mod(phiDial + TAU, TAU);
			float pPhiMod = mod(pPhi, TAU);
			float arcDist = mod(pPhiMod - phiPos + TAU, TAU);
			float innerArcMask = step(arcDist, mix(2.2, TAU * 0.92, pmProg));
			float innerArc = stroke(rDial - 0.32, 0.044, aa) * innerArcMask;
			float innerRingBg = stroke(rDial - 0.32, 0.018, aa) * 0.38;
			ink = (rings + minTrack + hrTrack + rays + innerRingBg + innerArc * 1.18) * dialMask;
			flow += innerArc * 0.95 * dialMask;
			waveGlow += mix(vec3(1.0, 0.56, 0.68), vec3(0.46, 0.94, 1.0), nightMask) * innerArc * 0.85 * dialMask;
			// Soft ground contact shadow synchronized with the 100% symmetric equal-length (+---O--->) pointer (L=5.00m both ends)
			vec2 pDir = vec2(sin(pPhi), cos(pPhi));
			vec2 sunCast = vec2(mix(-0.22, 0.22, pmProg), -0.14);
			vec2 dp = d - sunCast * 0.95;
			float pAlong = dot(dp, pDir);
			float pPerp = abs(dot(dp, vec2(-pDir.y, pDir.x)));
			float ringShad = (1.0 - smoothstep(0.84, 1.02, length(dp))) * smoothstep(0.38, 0.52, length(dp));
			float mShaftShad = stroke(pPerp, 0.24, aa + 0.14) * smoothstep(0.76, 0.92, pAlong) * (1.0 - smoothstep(4.10, 4.26, pAlong));
			float headFrac = clamp((pAlong - 4.10) / 0.90, 0.0, 1.0);
			float headHalfW = mix(0.68, 0.03, headFrac);
			float mHeadShad = (1.0 - smoothstep(headHalfW - 0.04, headHalfW + aa + 0.14, pPerp)) * smoothstep(4.04, 4.16, pAlong) * (1.0 - smoothstep(4.92, 5.08, pAlong));
			float fStemShad = stroke(pPerp, 0.24, aa + 0.14) * smoothstep(-5.04, -4.90, pAlong) * (1.0 - smoothstep(-0.88, -0.76, pAlong));
			float fCrossShad = stroke(pAlong + 4.55, 0.18, aa + 0.13) * (1.0 - smoothstep(0.62, 0.78, pPerp));
			float ptrShad = max(max(ringShad, max(mShaftShad, mHeadShad)), max(fStemShad, fCrossShad));
			base *= 1.0 - 0.36 * ptrShad * dialMask;
			// Procedural twinkling stars on PM midnight side (pure analytic)
			vec2 starCell = floor(p * 1.15);
			vec2 starOff = fract(p * 1.15) - 0.5;
			float sHash = hash21(starCell);
			if (sHash > 0.78) {
				vec2 sPos = vec2(hash21(starCell + 7.3) - 0.5, hash21(starCell + 19.1) - 0.5) * 0.65;
				float twinkle = 0.55 + 0.45 * sin(songTime * (3.0 + sHash * 4.0) + sHash * TAU);
				float starDot = circle(starOff - sPos, 0.055, aa * 0.6) * nightMask * twinkle;
				ink += starDot * 0.95;
				flow += starDot * 0.65;
				waveGlow += vec3(0.76, 0.88, 1.0) * starDot * 0.72;
			}
			flow += duskRim * 0.75;
			waveGlow += vec3(1.0, 0.44, 0.16) * duskRim * 0.52;
		} else {
			// #27 (99.40-101.42s): enter the trance — minimalist fine concentric sink ripples centered on 101.42s
			base = vec3(0.052, 0.048, 0.135);
			pen = vec3(0.64, 0.54, 0.94);
			light = vec3(0.68, 0.58, 0.96);
			vec2 dv = vec2(x, (t - 101.42) * 9.8995);
			float r = length(dv);
			float rings = stroke(mod(r + songTime * 1.5, 3.20) - 1.60, 0.045, aa) * 0.28;
			ink = rings;
			flow += rings * 0.26;
			waveGlow += vec3(0.54, 0.42, 0.92) * (rings * 0.20);
		}
	} else if (t < 110.7) {
		base = vec3(0.055, 0.052, 0.112);
		pen = vec3(0.32, 0.72, 0.88);
		light = vec3(0.45, 0.86, 0.96);
		ink = stroke(mod(abs(x) - songTime * 1.8, 2.4) - 1.2, 0.022, aa) * (0.09 + pulse * 0.13);
		// #28 (103.64-107.28s): standing-wave soundboard harmonic flow
		if (t < 107.50) {
			float vEnv = smoothstep(103.55, 103.85, t) * (1.0 - smoothstep(107.15, 107.50, t));
			float nodeWave = abs(sin(p.y * 2.4)) * (0.35 + 0.65 * abs(sin(songTime * 26.0)));
			flow += nodeWave * 0.26 * vEnv * (0.65 + 0.35 * beat);
		}
	} else if (t < 118.32) {
		float leftSteps = 0.0;
		leftSteps += smoothstep(111.88, 112.00, songTime);
		leftSteps += smoothstep(112.83, 112.95, songTime);
		leftSteps += smoothstep(113.78, 113.90, songTime);
		leftSteps += smoothstep(114.69, 114.81, songTime);
		leftSteps += smoothstep(115.64, 115.76, songTime);
		leftSteps += smoothstep(116.62, 116.74, songTime);
		float powerDown = clamp(leftSteps / 6.0, 0.0, 1.0);
		vec3 pTone = powerDown < 0.5
			? mix(vec3(0.71, 0.75, 0.80), vec3(0.41, 0.46, 0.54), powerDown * 2.0)
			: mix(vec3(0.41, 0.46, 0.54), vec3(0.17, 0.22, 0.31), (powerDown - 0.5) * 2.0);
		base = pTone * pTone;
		light = mix(vec3(0.57, 0.072, 0.094), vec3(0.48, 0.10, 0.19), powerDown);
		pen = mix(vec3(0.14, 0.20, 0.27), vec3(0.008, 0.015, 0.032), powerDown);
		ink = grid(p, 4.55, 0.013, aa) * mix(0.26, 0.14, powerDown);
		glossy = mix(0.12, 0.28, powerDown);
	} else if (t < 125.66) {
		float eraser = songTime - t;
		if (eraser > 1.35 && songTime < 129.0) { discard; }
		flow = smoothstep(1.05, 1.31, eraser);
		base = vec3(0.052, 0.115, 0.147) * (1.0 - 0.54 * flow);
		light = kind > 2.5 ? vec3(0.97, 0.29, 0.14) : vec3(0.31, 0.68, 0.74);
		if (t >= 119.34) {
			// Seamless two-act data plane (erase fragments -> disheartened) matched to EraseFragmentsStage.gd
			float disMix = smoothstep(122.05, 122.65, t);
			base = mix(vec3(0.052, 0.115, 0.147), vec3(0.088, 0.068, 0.112), disMix) * (1.0 - 0.54 * flow);
			vec2 mCell = floor(p / 1.35);
			float mTone = 0.85 + 0.30 * hash21(mCell);
			base *= mix(1.0, mTone, 0.48);
			float majorGrid = grid(p, 1.35, 0.024, aa);
			float subGrid = grid(p, 0.675, 0.011, aa) * 0.22;
			vec2 sCell = floor(p / 0.675);
			vec2 sOff = fract(p / 0.675) - 0.5;
			float cellBit = step(0.64, hash21(sCell + vec2(3.7, 9.1))) * (1.0 - smoothstep(0.09, 0.15, max(abs(sOff.x), abs(sOff.y))));
			ink = clamp(majorGrid * 0.34 + subGrid + cellBit * 0.14, 0.0, 1.0);
			pen = mix(vec3(0.38, 0.82, 0.88), vec3(0.76, 0.42, 0.54), disMix);
			float splitSong = 118.22 + (122.26 - 119.36) / 1.12;
			float waveT = songTime < 118.22 ? 118.36 : (songTime < splitSong ? 119.36 + (songTime - 118.22) * 1.12 : 122.26 + (songTime - splitSong) * 1.05);
			float erasedHere = smoothstep(t - 0.12, t + 0.08, waveT);
			float cutFlash = gauss(t - waveT, 0.16) * step(118.18, songTime);
			vec3 keepCol = mix(vec3(0.28, 0.94, 0.98), vec3(0.98, 0.34, 0.50), disMix);
			vec3 cutRed = mix(vec3(1.00, 0.24, 0.44), vec3(1.00, 0.52, 0.38), disMix);
			vec3 accentCol = mix(cutRed, vec3(0.42, 0.92, 0.98), disMix * 0.65);
			if (isTopFace && COLOR.b > 0.05) {
				float carvedDist = max(0.0, (COLOR.b - 0.10) * 10.0);
				float carvedEdge = (1.0 - smoothstep(0.035, 0.15, carvedDist)) * erasedHere;
				float innerRim = (1.0 - smoothstep(0.14, 0.36, carvedDist)) * erasedHere;
				float scarPulse = (1.0 - smoothstep(0.02, 0.24, carvedDist)) * cutFlash;
				float toothBit = step(0.58, hash21(floor(p / 0.675) + vec2(11.3, 5.7)));
				vec3 edgeTint = mix(keepCol, accentCol, clamp(toothBit * 0.24, 0.0, 1.0));
				edgeTint = mix(edgeTint, cutRed, clamp(scarPulse * 0.90, 0.0, 1.0));
				light = mix(light, edgeTint, clamp(max(carvedEdge, scarPulse), 0.0, 1.0));
				rim = carvedEdge * 1.12;
				flow = max(flow, carvedEdge * 0.46 + scarPulse * 1.35 + cutFlash * 0.30);
				waveGlow += keepCol * (carvedEdge * 0.38 + innerRim * 0.14) + cutRed * (scarPulse * 0.90 + cutFlash * 0.14);
			} else {
				light = mix(base * 0.40, mix(keepCol, cutRed, clamp(cutFlash * 0.85 + 0.22, 0.0, 1.0)), erasedHere);
				rim = 0.0;
			}
			rule = 0.0;
		} else {
			// #31 (118.46-119.34s): entry mosaic tile grid before erase zone
			float f31 = smoothstep(118.40, 118.70, t) * smoothstep(0.15, 0.85, t - songTime);
			vec2 mCell = floor(p / 1.35);
			float mTone = 0.84 + 0.32 * hash21(mCell);
			base *= mix(1.0, mTone, f31 * 0.55);
			ink = grid(p, 1.35, 0.024, aa) * 0.32 * f31;
			pen = vec3(0.38, 0.82, 0.88);
			rim *= 0.65;
			rule = 0.0;
		}
	} else if (t < 147.80) {
		if (t >= 146.70) {
			// Sleek narrow raised straight observation runway leading cleanly onto ivory Card 01
			base = vec3(0.036, 0.032, 0.068);
			light = vec3(1.0, 0.22, 0.34);
			pen = vec3(0.76, 0.34, 0.44);
			ink = stroke(x, 0.035, aa) * 0.22 * step(0.45, fract(p.y * 0.42)) + grid(p, 2.2, 0.015, aa) * 0.10;
			glossy = 0.26;
		} else {
			base = vec3(0.083, 0.025, 0.067);
			light = vec3(1.0, 0.058, 0.16);
			pen = vec3(0.81, 0.24, 0.22);
			ink = grid(p, 2.4, 0.02, aa) * 0.15;
			if (t <= 125.82 && isTopFace && COLOR.b > 0.05) {
				float splitSongE = 118.22 + (122.26 - 119.36) / 1.12;
				float waveTE = songTime < 118.22 ? 118.36 : (songTime < splitSongE ? 119.36 + (songTime - 118.22) * 1.12 : 122.26 + (songTime - splitSongE) * 1.05);
				float erLip = smoothstep(t - 0.12, t + 0.08, waveTE);
				float lipDist = max(0.0, (COLOR.b - 0.10) * 10.0);
				float lipEdge = (1.0 - smoothstep(0.035, 0.16, lipDist)) * erLip;
				rim = max(rim, lipEdge * 1.10);
				waveGlow += vec3(1.00, 0.26, 0.42) * lipEdge * 0.42;
			}
			// #33 (131.38-133.66s): ILLEGAL ARGUMENTS crimson error bars & glitch seam flash
			if (t > 131.25 && t < 133.75) {
				float gAct = smoothstep(131.05, 131.38, songTime);
				float e33 = smoothstep(131.25, 131.42, t) * (1.0 - smoothstep(133.52, 133.75, t)) * gAct;
				float gTick = floor(songTime * 11.0);
				float barHash = hash21(vec2(floor(p.y * 1.4), gTick));
				float errBar = step(0.68, barHash) * e33;
				float sliceSeam = stroke(fract(t * 3.1) - 0.5, 0.04, 0.02) * e33 * smoothstep(0.42, 0.68, t - songTime);
				base = mix(base, vec3(0.32, 0.025, 0.065), errBar * 0.72);
				ink = clamp(ink + errBar * 0.55 + sliceSeam * 0.75, 0.0, 1.0);
				pen = mix(pen, vec3(1.0, 0.14, 0.22), clamp(errBar + sliceSeam, 0.0, 1.0));
				flow += errBar * 0.65 + sliceSeam * 0.85;
				waveGlow += vec3(1.0, 0.08, 0.18) * (errBar * 0.42 + sliceSeam * 0.65);
			}
		}
	} else if (t < 158.95) {
		float card = round(COLOR.r * 15.0);
		// All 12 cards start as matching warm-ivory punch cards; intact Cards 1-8 carry the same subtle die-cut zigzag contour as Card 9 before shatter.
		base = vec3(0.78, 0.70, 0.58);
		pen = vec3(0.28, 0.11, 0.16);
		light = vec3(0.82, 0.18, 0.26);
		bool outerWing = COLOR.b > 0.05;
		float seamDist = outerWing ? max(0.0, (COLOR.b - 0.10) * 10.0) * 0.70710678 : 99.0;
		float zigHairline = outerWing ? stroke(seamDist - 0.012, 0.016, aa) * 0.24 : 0.0;
		if (card <= 4.5) {
			if (outerWing) {
				base *= vec3(0.952, 0.940, 0.952);
			}
			float gW = outerWing ? 0.025 : 0.065;
			ink = stroke(abs(x) - 3.95, 0.024, aa) * 0.45 + gW * grid(p, 1.10, 0.012, aa) + zigHairline;
			if (abs(x) > 4.05) {
				ink += 0.18 * stroke(mod(p.y, 1.10) - 0.55, 0.016, aa);
			}
			rim *= 0.14;
			rule *= 0.16;
			flow = pulse * beat * 0.35;
			glossy = 0.22;
		} else if (card <= 8.5) {
			float deg = clamp((card - 5.0) / 3.0, 0.0, 1.0);
			float cardAct = smoothstep(151.15 + (card - 5.0) * 0.92, 151.68 + (card - 5.0) * 0.92, songTime);
			float crtCol = fract(sin(floor(p.x * 16.0) * 127.1 + floor(songTime * 18.0) * 19.3) * 43758.5);
			vec3 weathered = mix(vec3(0.76, 0.70, 0.60), vec3(0.60, 0.55, 0.50), deg);
			float zigA = (abs(fract(p.y * 0.38 + card * 0.37) - 0.5) * 2.0 - 0.5) * 2.4;
			float crackA = stroke(zigA - x * 0.78, 0.018 + deg * 0.012, aa);
			base = mix(base, weathered * (0.95 + 0.08 * crtCol), cardAct);
			if (outerWing) {
				base *= vec3(0.952, 0.940, 0.952);
			}
			pen = mix(pen, vec3(0.18, 0.10, 0.12), cardAct);
			rim *= 0.14 * (1.0 - cardAct * 0.6);
			rule *= 0.16 * (1.0 - cardAct);
			float gW2 = outerWing ? 0.025 : 0.065;
			ink = stroke(abs(x) - 3.95, 0.024, aa) * 0.42 * (1.0 - cardAct * 0.45) + gW2 * grid(p, 1.10, 0.012, aa) + zigHairline + crackA * cardAct * (0.35 + deg * 0.35);
			if (isTopFace && COLOR.a < 0.99) {
				float tornDist2 = COLOR.a * 4.0;
				float tearExp2 = max(cardAct, smoothstep(t - 0.68, t - 0.34, songTime) * step(151.40, songTime));
				float fiber2 = 0.55 + 0.45 * sin(p.y * 23.0 + hash21(floor(p * 6.0)) * 6.283);
				float rawLip2 = (1.0 - smoothstep(0.018, 0.068, tornDist2)) * tearExp2;
				float frayShade2 = (1.0 - smoothstep(0.04, 0.20, tornDist2)) * tearExp2 * fiber2;
				base = mix(base, vec3(0.46, 0.36, 0.27), frayShade2 * 0.48);
				base = mix(base, vec3(0.92, 0.86, 0.74), rawLip2 * 0.58);
				ink = clamp(ink + frayShade2 * 0.34, 0.0, 1.0);
			}
			flow = pulse * beat * 0.42;
			glossy = mix(0.22, 0.30, cardAct);
		} else {
			// Part 3 (Cards 9-12): seamless warm-ivory matching Cards 1-8 before shatter, NO red zigzag border.
			float deg3 = clamp((card - 9.0) / 3.0, 0.0, 1.0);
			float cardAct3 = smoothstep(154.85 + (card - 9.0) * 0.90, 155.35 + (card - 9.0) * 0.90, songTime);
			vec3 exposedTone = mix(vec3(0.84, 0.76, 0.63), vec3(0.76, 0.70, 0.62), deg3);
			base = mix(base, exposedTone, cardAct3);
			rim = 0.0;
			rule = 0.0;
			ink = 0.06 * grid(p, 1.10, 0.012, aa);
			if (isTopFace && COLOR.a < 0.99) {
				float tornDist3 = COLOR.a * 4.0;
				float tearExp3 = max(cardAct3, smoothstep(t - 0.72, t - 0.36, songTime) * step(155.05, songTime));
				float fiber3 = 0.50 + 0.50 * sin(p.y * 27.0 + hash21(floor(p * 7.0)) * 6.283);
				float rawLip3 = (1.0 - smoothstep(0.020, 0.075, tornDist3)) * tearExp3;
				float frayShade3 = (1.0 - smoothstep(0.045, 0.23, tornDist3)) * tearExp3 * fiber3;
				base = mix(base, vec3(0.42, 0.32, 0.24), frayShade3 * 0.54);
				base = mix(base, vec3(0.94, 0.88, 0.76), rawLip3 * 0.62);
				ink = clamp(ink + frayShade3 * 0.38, 0.0, 1.0);
			}
			if (card > 11.5) {
				float white = smoothstep(157.95, 158.55, songTime);
				base = mix(base, vec3(0.008, 0.012, 0.024), white);
				light = mix(light, vec3(0.94, 0.96, 1.0), white);
				rim = stroke(edge - 0.105, 0.075, aa) * white * smoothstep(158.50, 158.95, t);
				ink *= 1.0 - white;
			}
			flow = pulse * beat * 0.30;
			glossy = 0.22;
		}
	} else if (t < 162.72) {
		// #36 (159.01-162.72s): Eins..六 — EXECUTION! Zone B safe B&W sonic grating + 161.75s crimson center seam split
		base = vec3(0.008, 0.012, 0.024);
		float exSplit = smoothstep(161.73, 161.82, songTime);
		light = mix(vec3(0.89, 0.92, 1.0), vec3(1.0, 0.01, 0.03), exSplit);
		float grate = countGrating(x, songTime, 159.01, aa)
			+ countGrating(x, songTime, 159.48, aa)
			+ countGrating(x, songTime, 159.90, aa)
			+ countGrating(x, songTime, 160.33, aa)
			+ countGrating(x, songTime, 160.80, aa)
			+ countGrating(x, songTime, 161.25, aa);
		float rungs = stroke(mod(p.y, 1.8) - 0.9, 0.024, aa) * 0.24;
		float seam = stroke(x, 0.07 + 0.18 * exSplit, aa) * exSplit;
		float seamShock = stroke(abs(x) - max(0.0, songTime - 161.75) * 16.0, 0.15, aa) * exSplit * exp(-max(0.0, songTime - 161.75) * 5.5);
		pen = mix(vec3(0.95, 0.97, 1.0), vec3(1.0, 0.06, 0.10), clamp(seam + seamShock, 0.0, 1.0));
		ink = clamp(grate * (1.0 - exSplit) + rungs + seam * 1.15 + seamShock * 0.95, 0.0, 1.0);
		flow = pulse + grate * 0.65 * (1.0 - exSplit) + (seam * 1.15 + seamShock * 1.35);
		waveGlow += vec3(0.95, 0.98, 1.0) * grate * 0.55 * (1.0 - exSplit) + vec3(1.0, 0.04, 0.08) * (seam * 0.85 + seamShock * 0.95);
		glossy = 0.74;
	} else if (t < 177.38) {
		base = mix(vec3(0.76, 0.79, 0.83), vec3(0.23, 0.15, 0.32), smoothstep(169.55, 175.9, t));
		light = vec3(0.89, 0.44, 0.19);
		pen = vec3(0.37, 0.22, 0.37);
		ink = grid(p, 3.8, 0.015, aa) * 0.18;
		if (t > 169.72 && t < 175.8) {
			float r = length(vec2(x, (t - 171.58) * 9.8995));
			ink += stroke(mod(r, 2.1) - 1.05, 0.04, aa) * 0.6;
		}
	} else if (t < 192.68) {
		// Fallback twilight amethyst tone (177.18..192.68s is authored by AloneArchipelagoStage.gd)
		base = vec3(0.068, 0.042, 0.132);
		pen = vec3(0.96, 0.78, 0.56);
		light = vec3(0.98, 0.42, 0.60);
		ink = grid(p, 2.6, 0.015, aa) * 0.14;
	} else {
		float c5ColdSnap = smoothstep(192.34, 192.44, songTime);
		base = mix(vec3(0.065, 0.033, 0.105), vec3(0.028, 0.042, 0.088), c5ColdSnap);
		light = mix(vec3(0.98, 0.48, 0.62), vec3(0.42, 0.82, 0.98), c5ColdSnap);
		ink = 0.13 * stroke(mod(p.y, 9.12) - 4.56, 0.025, aa);
		if (t > 192.68) {
			float fade = smoothstep(0.18, 1.35, songTime - t);
			float progress = smoothstep(193.22, 205.4, t);
			float approachGlow = smoothstep(205.16, 205.95, t);
			float execCut = clamp(max(powerOff, smoothstep(205.98, 206.60, songTime)), 0.0, 1.0);
			float cutSurge = exp(-pow((execCut - 0.14) / 0.10, 2.0)) * step(0.005, execCut);
			vec3 coldBaseStart = vec3(0.028, 0.042, 0.088);
			vec3 warmBaseStart = vec3(0.067, 0.040, 0.099);
			vec3 walkBase = mix(mix(warmBaseStart, coldBaseStart, c5ColdSnap), vec3(0.020, 0.030, 0.066), progress);
			walkBase = mix(walkBase, vec3(0.018, 0.022, 0.048), approachGlow);
			base = walkBase * (1.0 - 0.72 * fade) * (1.0 - 0.88 * execCut);
			vec3 coldLightStart = vec3(0.42, 0.82, 0.98);
			vec3 warmLightStart = vec3(0.98, 0.48, 0.62);
			vec3 walkLight = mix(mix(warmLightStart, coldLightStart, c5ColdSnap), vec3(0.74, 0.92, 0.96), progress);
			walkLight = mix(walkLight, vec3(1.0, 0.84, 0.38), approachGlow * 0.72);
			walkLight = mix(walkLight, vec3(1.0, 0.22, 0.30), cutSurge * 0.65);
			light = walkLight * (1.0 - 0.92 * fade) * (1.0 - 0.96 * execCut);
			rim = stroke(edge - 0.083, 0.063, aa) * (1.0 - 0.92 * execCut);
			flow = cutSurge * 0.45;
			ink = 0.0;
			rule = 0.0;
		}
	}

	if (kind < 0.5 && edge < 0.0 && t > 38.65 && t < 51.64) {
		float d = abs(edge);
		float blindSheet = smoothstep(48.18, 48.45, t) * (1.0 - smoothstep(49.45, 49.82, t))
			* smoothstep(47.82, 48.30, songTime) * smoothstep(0.45, 0.95, t - songTime);
		base *= mix(0.72, 0.26, smoothstep(0.0, 8.0, d)) * mix(1.0, 0.06, blindSheet);
		float screenTicks = stroke(mod(p.y, 0.5) - 0.25, 0.016, aa) * stroke(d - 0.7, 0.22, aa);
		vec2 pWing = p;
		float acWingEnv = 0.0;
		float acWingRipple = 0.0;
		float dcWingFlash = 0.0;
		float dcWingCore = 0.0;
		vec3 acWingCol = vec3(0.23, 0.78, 0.75);
		if (t >= 44.52 && t < 48.95) {
			float acTimeW = songTime;
			if (songTime >= 43.56 && songTime < 44.52) {
				float abUW = clamp((songTime - 43.56) / 0.06, 0.0, 1.0);
				float frozenTW = 43.56 + 0.03 * (2.0 * abUW - abUW * abUW);
				acTimeW = mix(frozenTW, songTime, smoothstep(44.38, 44.52, songTime));
			}
			float dcActW = smoothstep(47.03, 47.05, songTime);
			float dcFrontW = 47.04 + max(0.0, songTime - 47.04) * 7.2;
			float dcMixW = dcActW * (1.0 - smoothstep(dcFrontW - 0.16, dcFrontW + 0.16, t));
			dcWingFlash = dcActW * gauss(t - dcFrontW, 0.10) * (1.0 - smoothstep(48.50, 48.85, t));
			dcWingCore = dcActW * gauss(t - dcFrontW, 0.028) * (1.0 - smoothstep(48.50, 48.85, t));
			acWingEnv = smoothstep(44.52, 44.95, t) * (1.0 - smoothstep(48.45, 48.85, t)) * (1.0 - dcMixW);
			float acPhaseW = t * 7.4 - acTimeW * 5.6;
			float acWaveW = sin(acPhaseW);
			float acEchoWaveW = sin(acPhaseW + 0.85);
			pWing.x += 1.25 * acWaveW * acWingEnv;
			float outerEcho1 = stroke(d - (1.32 + 0.52 * acWaveW * acWingEnv), 0.026, aa);
			float outerEcho2 = stroke(d - (2.85 + 0.74 * acEchoWaveW * acWingEnv), 0.020, aa) * 0.65;
			acWingRipple = clamp(outerEcho1 * 0.34 + outerEcho2 * 0.24, 0.0, 0.55) * acWingEnv;
			float polW = 0.5 + 0.5 * (x >= 0.0 ? acWaveW : -acWaveW);
			acWingCol = mix(vec3(1.0, 0.58, 0.14), vec3(0.06, 0.92, 1.0), polW);
		}
		ink = (0.06 * grid(pWing, 1.0, 0.015, aa) + 0.10 * grid(pWing, 5.0, 0.021, aa) + screenTicks * 0.38) * (1.0 - smoothstep(48.45, 49.25, t));
		ink += 0.16 * stroke(d - 1.32, 0.02, aa) * (1.0 - acWingEnv);
		if (acWingRipple > 0.001 || dcWingFlash > 0.001) {
			ink = clamp(ink + acWingRipple + dcWingFlash * 0.35 + dcWingCore * 0.55, 0.0, 1.0);
			pen = mix(vec3(0.23, 0.78, 0.75), mix(acWingCol, vec3(0.45, 0.98, 1.0), clamp(dcWingFlash + dcWingCore, 0.0, 1.0)), clamp(acWingRipple * 1.4 + dcWingFlash + dcWingCore, 0.0, 1.0));
			flow += acWingRipple * 0.55 + dcWingFlash * 0.85 + dcWingCore * 0.75;
			waveGlow += acWingCol * acWingRipple * 0.34 + vec3(0.14, 0.86, 1.0) * dcWingFlash * 0.32 + vec3(0.55, 1.0, 1.0) * dcWingCore * 0.45;
		}
		// #10/#11 outer-wing silky water-ripple grid (matches from AC seamlessly) + 180ms fast crimson laser slam & crisp shock ring
		if (t < 44.52) {
			float limSnapW = smoothstep(43.59, 43.65, songTime);
			float limZoneW = smoothstep(40.90, 41.55, t) * (1.0 - smoothstep(44.36, 44.52, t));
			float preCharge = stroke(d - 8.5, 0.16, aa) * smoothstep(42.45, 42.95, songTime) * (1.0 - smoothstep(43.46, 43.52, songTime)) * limZoneW;

			float slamRawW = clamp((songTime - 43.48) / 0.18, 0.0, 1.0);
			float slamUW = 1.0 - pow(1.0 - slamRawW, 3.0);
			float slamActW = smoothstep(43.46, 43.49, songTime) * (1.0 - smoothstep(43.82, 44.32, songTime)) * limZoneW;
			float slamDW = mix(8.5, 0.0, slamUW);
			float slamCoreW = stroke(d - slamDW, 0.20, aa) * slamActW;
			float slamWakeW = smoothstep(slamDW - 0.06, slamDW + 0.12, d) * (1.0 - smoothstep(slamDW + 0.12, slamDW + 1.35, d)) * (1.0 - slamRawW) * smoothstep(43.47, 43.50, songTime) * limZoneW;
			float limImpactW = exp(-pow((songTime - 43.65) / 0.11, 2.0)) * smoothstep(43.59, 43.64, songTime) * limZoneW;
			float ringR = max(0.0, (songTime - 43.64) * 18.0);
			float impactRingW = stroke(d - ringR, 0.24, aa) * limImpactW;
			float railClampHalo = exp(-d * 2.8) * limSnapW * limZoneW * (0.28 + limImpactW * 0.65);

			float redSlam = clamp(slamCoreW * 1.15 + slamWakeW * 0.55 + impactRingW * 1.05 + preCharge * 0.35 + railClampHalo * 0.55, 0.0, 1.25);
			pen = mix(vec3(0.23, 0.78, 0.75), vec3(1.0, 0.18, 0.26), clamp(redSlam + limSnapW * limZoneW * 0.55, 0.0, 1.0));
			ink = clamp(ink + redSlam * 0.85, 0.0, 1.0);
			flow += slamCoreW * 1.65 + slamWakeW * 0.65 + impactRingW * 1.35 + railClampHalo * 0.85;
			waveGlow += vec3(1.0, 0.10, 0.16) * (slamWakeW * 0.58 + preCharge * 0.28 + railClampHalo * 0.65)
				+ vec3(1.0, 0.66, 0.70) * (slamCoreW * 0.98 + impactRingW * 0.88);
		}
		ink *= mix(1.0, 0.08, blindSheet);
		waveGlow *= mix(1.0, 0.06, blindSheet);
	}
	if (isTopFace && ((t > 3.92 && t < 11.16) || (t > 29.42 && t < 33.48) || (t > 93.48 && t < 95.96) || (t > 104.0 && t < 108.0))) {
		rim = 0.0;
		rule = 0.0;
		ink += 0.12 * stroke(mod(p.y, 1.2) - 0.6, 0.018, aa) * step(edge, -1.0);
	}
	if (t < 7.6) {
		float charge = switchAt < 0.0 ? 0.0 : smoothstep(0.0, 0.42, songTime - switchAt - abs(x) * 0.027 - max(0.0, t - 1.0) * 0.34);
		base *= mix(0.23, 1.0, charge);
		ink *= mix(0.05, 1.0, charge);
		light *= mix(0.42, 1.0, charge);
		waveGlow *= mix(0.15, 1.0, charge);
	}
	if (t > 118.32 && t < 134.0) {
		float arrive = smoothstep(117.61, 118.32, songTime);
		float aheadSteps = 0.0;
		aheadSteps += smoothstep(111.88, 112.00, songTime);
		aheadSteps += smoothstep(112.83, 112.95, songTime);
		aheadSteps += smoothstep(113.78, 113.90, songTime);
		aheadSteps += smoothstep(114.69, 114.81, songTime);
		aheadSteps += smoothstep(115.64, 115.76, songTime);
		aheadSteps += smoothstep(116.62, 116.74, songTime);
		float aheadDrop = clamp(aheadSteps / 6.0, 0.0, 1.0);
		vec3 aheadTone = aheadDrop < 0.5
			? mix(vec3(0.71, 0.75, 0.80), vec3(0.41, 0.46, 0.54), aheadDrop * 2.0)
			: mix(vec3(0.41, 0.46, 0.54), vec3(0.17, 0.22, 0.31), (aheadDrop - 0.5) * 2.0);
		base = mix(aheadTone * aheadTone, base, arrive);
		ink *= arrive;
		light *= arrive;
		waveGlow *= arrive;
	}
	float countShade = smoothstep(158.37, 158.98, songTime) * (1.0 - smoothstep(162.69, 162.91, songTime));
	if (t > 162.68) {
		float fade = countShade * smoothstep(162.68, 163.05, t);
		base *= 1.0 - fade;
		light *= 1.0 - fade;
		ink *= 1.0 - fade;
		waveGlow *= 1.0 - fade;
	}
	float lift = round(COLOR.g * 4.0);
	if (lift > 0.5) {
		ink = 0.0;
		rule = 0.0;
		rim = 0.0;
		flow = pulse * 0.21;
		waveGlow = vec3(0.0);
		glossy = 0.16;
		if (lift < 1.5) {
			base = vec3(0.018, 0.099, 0.145);
			light = vec3(0.15, 0.77, 0.74);
		} else if (lift < 2.5) {
			base = vec3(0.106, 0.046, 0.142);
			light = vec3(0.94, 0.58, 0.34);
		} else if (lift < 3.5) {
			base = vec3(0.022, 0.083, 0.16);
			light = mix(vec3(0.21, 0.81, 0.88), vec3(1.0, 0.37, 0.46), smoothstep(97.1, 98.1, t));
		} else {
			float lock = smoothstep(171.82, 172.74, t);
			float rewindMask = smoothstep(169.85, 170.35, t) * (1.0 - smoothstep(172.70, 173.25, t))
				* smoothstep(169.75, 170.25, songTime) * (1.0 - smoothstep(172.84, 173.25, songTime));
			float trapMask = smoothstep(173.25, 173.75, t) * (1.0 - smoothstep(175.55, 175.80, t));
			base = mix(vec3(0.44, 0.60, 0.67), vec3(0.036, 0.052, 0.132), lock);
			pen = mix(vec3(0.86, 0.96, 1.0), vec3(0.22, 0.44, 0.64), lock);
			light = mix(vec3(0.84, 0.98, 1.0), vec3(0.98, 0.54, 0.30), lock);
			glossy = mix(0.32, 0.42, lock);
			// Precision porcelain drafting micro-grid & crisp luminous bridge curb framing
			float subGrid = grid(p, 1.35, 0.016, aa) * 0.34 + grid(p, 4.05, 0.032, aa) * 0.46;
			float centerRail = stroke(x, 0.022, aa) * 0.24;
			ink = clamp(subGrid + centerRail, 0.0, 0.82);
			rim = stroke(edge - 0.10, 0.075, aa) * 0.88;
			rule = stroke(edge - 0.34, 0.018, aa) * 0.52;
			// 3 synchronized EXECUTION crimson scanlines (164.78s, 169.23s, 172.88s)
			float s1 = step(164.72, songTime) * gauss(t - (164.78 + max(0.0, songTime - 164.78) * 6.2), 0.24) * exp(-max(0.0, songTime - 164.78) * 1.45);
			float s2 = step(169.17, songTime) * gauss(t - (169.23 + max(0.0, songTime - 169.23) * 6.2), 0.24) * exp(-max(0.0, songTime - 169.23) * 1.45);
			float s3 = step(172.82, songTime) * gauss(t - (172.88 + max(0.0, songTime - 172.88) * 6.0), 0.28) * exp(-max(0.0, songTime - 172.88) * 1.25);
			float execScan = clamp(s1 + s2 + s3, 0.0, 1.25);
			// Reverse-traveling cyan-silver rewind wave during "If I can have you back" (170.12-172.88s)
			float rewRipple = stroke(fract(p.y * 0.38 + songTime * 2.6 - abs(x) * 0.22) - 0.5, 0.045, aa) * rewindMask;
			// Rhythmic crimson containment ticks on "Though we are trapped" (173.48-175.78s)
			float trapTick = stroke(fract(p.y * 0.52) - 0.5, 0.05, aa) * smoothstep(0.55, 1.35, abs(x)) * trapMask;
			light = mix(light, vec3(0.44, 0.96, 1.0), clamp(rewindMask * 0.65 + rewRipple * 0.85, 0.0, 1.0));
			light = mix(light, vec3(1.0, 0.20, 0.34), clamp(execScan * 0.95 + trapTick * 0.72, 0.0, 1.0));
			flow = pulse * 0.26 + execScan * 1.35 + rewRipple * 0.58 + trapTick * (0.45 + 0.35 * beat);
			waveGlow = vec3(1.0, 0.16, 0.30) * (execScan * 1.15 + trapTick * 0.36)
				+ vec3(0.32, 0.92, 1.0) * (rewRipple * 0.52);
		}
	}
	vec3 col = mix(base, pen, clamp(ink, 0.0, 1.0));
	float edgeWeight = max(rim * 0.85, rule * 0.33);
	float emission = 0.08 + 0.30 * edgeWeight;
	if (lift > 0.5 && kind > 0.5) {
		bool lip = abs(kind - 4.0) < 0.1 || abs(kind - 2.0) < 0.1;
		col = base * mix(0.18, 0.54, abs(NORMAL.x));
		edgeWeight = lip ? 0.83 : 0.014;
		emission = lip ? 0.26 : 0.0;
		if (lift > 3.5 && !lip) {
			float wallFlute = stroke(fract(p.y * 0.44) - 0.5, 0.042, aa);
			col = mix(col, base * 0.72, wallFlute * 0.45);
			edgeWeight = 0.06 + wallFlute * 0.34;
			emission = 0.12 + wallFlute * 0.24;
		}
	} else if (kind > 4.5 && kind < 5.5) {
		float face = abs(NORMAL.x);
		col = vec3(0.009, 0.009, 0.028) + base * (0.13 + 0.32 * face);
		edgeWeight = 0.0;
	} else if (kind > 0.5 && !isFlipUnderside) {
		col = base * 0.34;
		edgeWeight = kind > 3.5 ? 1.0 : (kind > 2.5 ? 0.59 : (kind > 1.5 ? 0.70 : 0.07));
		emission = kind > 3.5 ? 0.84 : 0.23;
		if (t >= 119.34 && t <= 125.82 && kind > 2.5 && kind < 3.5) {
			float splitSongW = 118.22 + (122.26 - 119.36) / 1.12;
			float wT = songTime < 118.22 ? 118.36 : (songTime < splitSongW ? 119.36 + (songTime - 118.22) * 1.12 : 122.26 + (songTime - splitSongW) * 1.05);
			float erWall = smoothstep(t - 0.12, t + 0.08, wT);
			edgeWeight = 0.68 * erWall;
			emission = 0.42 * erWall;
		}
		if (t >= 151.35 && t < 158.95 && kind > 0.5 && kind < 1.5 && round(COLOR.r * 15.0) >= 4.5) {
			col = mix(vec3(0.42, 0.33, 0.25), vec3(0.28, 0.22, 0.17), smoothstep(155.0, 158.8, t));
			edgeWeight = 0.04;
			emission = 0.06;
		}
		if (t >= 146.70 && t < 147.80 && kind > 2.5 && kind < 3.5) {
			edgeWeight = 0.12;
			emission = 0.14;
		}
		if (isFlipSlab && (kind < 1.5 || (kind > 2.5 && kind < 3.5))) {
			col = mix(base * 0.52, light, 0.48);
			edgeWeight = max(edgeWeight, 0.74);
			emission = max(emission, 0.56);
		}
	} else {
		col *= 1.0 - 0.14 * rim;
	}
	ALBEDO = mix(col, light, edgeWeight);
	EMISSION = col * 0.055 + light * edgeWeight * (emission + 0.13 * beat + flow) + (isTopFace ? waveGlow : vec3(0.0));
	METALLIC = glossy * 0.25;
	ROUGHNESS = 0.83 - glossy * 0.65;
}
