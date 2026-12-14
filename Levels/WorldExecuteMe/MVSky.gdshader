shader_type sky;

uniform vec3 zenithColor : source_color = vec3(0.035, 0.055, 0.095);
uniform vec3 horizonColor : source_color = vec3(0.065, 0.095, 0.145);
uniform vec3 nadirColor : source_color = vec3(0.015, 0.022, 0.038);
uniform vec3 gridColor : source_color = vec3(0.28, 0.56, 0.68);
uniform float gridStrength : hint_range(0.0, 0.25) = 0.035;
uniform float skyExposure : hint_range(0.5, 1.2) = 0.95;

uniform highp float songTime = 0.0;
uniform float beatPulse : hint_range(0.0, 1.0) = 0.0;
uniform float vocalEnv : hint_range(0.0, 1.0) = 0.0;
uniform float sunAzimuth = 0.0;
uniform float sunElevation = 0.4;
uniform float sunStrength : hint_range(0.0, 1.0) = 0.0;
uniform float auroraStrength : hint_range(0.0, 1.0) = 0.0;
uniform float pulseRingStrength : hint_range(0.0, 1.0) = 0.0;
uniform float voidCrackStrength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fogHorizonColor : source_color = vec3(0.11, 0.23, 0.26);
uniform float fogHorizonBlend : hint_range(0.0, 1.0) = 0.45;
uniform float webFastSky : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float mist(vec2 p) {
	vec2 id = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(id), hash(id + vec2(1,0)), f.x), mix(hash(id + vec2(0,1)), hash(id + vec2(1)), f.x), f.y);
}

float band(float x, float width) {
	return 1.0 - smoothstep(0.0, width, abs(x));
}

float skyWindow(float t0, float t1, float t2, float t3) {
	return smoothstep(t0,t1,songTime) * (1.0 - smoothstep(t2,t3,songTime));
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	if (AT_CUBEMAP_PASS) {
		vec3 cubemapTop = mix(horizonColor, zenithColor, smoothstep(0.0, 0.8, max(dir.y, 0.0)));
		COLOR = max(mix(nadirColor, cubemapTop, smoothstep(-0.35, 0.15, dir.y)) * skyExposure, vec3(0.0));
	} else {
	float depth = clamp(-dir.y, 0.0, 1.0);
	vec2 ray = dir.xz / max(0.62, 1.0 - dir.y);
	vec2 lens = SCREEN_UV;
	float az = atan(dir.x, dir.z) / TAU;
	float t = songTime;
	float garden = skyWindow(73.8,75.1,102.6,103.9);
	float depWin = skyWindow(110.70,111.05,118.20,118.55);
	float frost = skyWindow(113.4,114.5,130.5,131.7) * (1.0 - depWin);
	float white = skyWindow(162.45,163.4,175.8,176.7);
	float phase = skyWindow(23.2,25.4,71.2,74.0);
	float protocol = skyWindow(128.9,134.5,160.7,162.6);
	float night = skyWindow(175.9,177.6,204.7,208.1);
	float love = skyWindow(182.5,186.2,192.34,192.44);
	float coldSolitude = smoothstep(192.34,192.44,songTime);
	float soft = clamp(garden + frost + white,0.0,1.0);
	float lightSky = smoothstep(0.10,0.42,dot(horizonColor,vec3(0.22,0.7,0.08)));
	float dark = 1.0 - lightSky;
	float y = mix(lens.y, depth, 0.36);
	float azFade = 1.0 - smoothstep(0.88,0.998,depth);
	float scroll = t * 0.022;
	vec3 skyTop = mix(horizonColor, zenithColor, smoothstep(0.04,0.82,dir.y));
	vec3 base = mix(skyTop, nadirColor, smoothstep(0.0,1.06,y));
	vec3 lit = mix(vec3(0.035,0.26,0.33),vec3(0.09,0.32,0.66),phase);
	lit = mix(lit,vec3(0.35,0.13,0.48),skyWindow(53.2,61.0,69.5,74.4));
	lit = mix(lit,vec3(0.18,0.16,0.38),skyWindow(100.0,104.3,128.0,131.4));
	lit = mix(lit,vec3(0.52,0.032,0.077),protocol);
	vec3 nightLit = mix(vec3(0.22,0.083,0.55),vec3(0.61,0.086,0.24),love);
	nightLit = mix(nightLit,vec3(0.032,0.145,0.34),coldSolitude);
	lit = mix(lit,nightLit,night);
	vec3 spark = mix(vec3(0.32,0.88,1.0),vec3(1.0,0.46,0.29),protocol);
	vec3 nightSpark = mix(vec3(1.0,0.79,0.54),vec3(0.58,0.86,1.0),coldSolitude);
	spark = mix(spark,nightSpark,night);
	vec2 field = ray * 3.1 + vec2(scroll * 0.42, -scroll * 0.3);
	float haze = webFastSky > 1.5
		? mist(field)
		: (webFastSky > 0.5
			? (mist(field) * 0.64 + mist(field * 2.55 + vec2(0.0, scroll)) * 0.36)
			: (mist(field) * 0.55 + mist(field * 2.47 + vec2(0.0,scroll)) * 0.32 + mist(field * 5.3) * 0.13));
	float lightX = mix(0.23,0.78,0.5 + 0.5 * sin(t * 0.089));
	float sweep = lens.y - 0.24 + (lens.x - lightX) * 0.34 - 0.11 * sin(ray.x * 6.0 + t * 0.10);
	float halo = exp(-abs(sweep) * 4.5);
	vec2 axis = (lens - vec2(lightX,0.24)) * vec2(1.25,0.86);
	float backlight = exp(-dot(axis,axis) * 8.0);
	base += dark * lit * (0.012 + 0.19 * haze * haze + (halo + 0.68 * backlight) * (0.041 + haze * 0.12));
	base += dark * spark * backlight * (0.021 + 0.023 * pulseRingStrength + 0.006 * vocalEnv);

	// Far silhouettes follow world azimuth. Integer repeats meet at the panorama seam.
	if (dark * (1.0 - night) * (1.0 - depWin) > 0.01) {
		int maxSkylineLayers = webFastSky > 1.5 ? 1 : 2;
		for (int i=0; i<maxSkylineLayers; i++) {
			float layer = float(i);
			float count = mix(148.0,84.0,layer);
			float x = az * count + scroll * (1.8 + layer * 2.2);
			float id = mod(floor(x),count);
			float r = hash(vec2(id,layer + 3.0));
			float u = fract(x);
			float cap = 0.25 + layer * 0.17 + 0.32 * r + 0.11 * sin(az * TAU * 6.0 + layer + scroll);
			cap -= 0.035 * step(0.75,r) * step(0.24,u) * step(u,0.74);
			float skyline = smoothstep(cap - 0.002,cap + 0.002,y);
			float strength = dark * (1.0 - night) * (1.0 - 0.68*phase) * azFade * (1.0 - smoothstep(0.57,0.91,y));
			base = mix(base, nadirColor * 0.58, skyline * strength * (0.28 + 0.29 * layer));
			float window = step(0.76,r) * band(u - 0.22,0.038) * smoothstep(0.015,0.025,y-cap) * band(y - cap,0.18);
			float facet = (1.0 - smoothstep(0.09,0.4,u)) * skyline * band(y-cap,0.18);
			base += strength * (spark * window * 0.17 + lit * facet * (0.065 + 0.022 * beatPulse));
		}
	}

	// Pale chapters are seen from above the cloud line.
	if (soft * lightSky > 0.005) {
		vec3 skyTint = mix(vec3(0.19,0.52,0.53),vec3(0.23,0.27,0.46),frost);
		skyTint = mix(skyTint,vec3(0.16,0.34,0.61),white);
		vec3 sun = mix(vec3(0.95,0.71,0.45),vec3(0.86,0.90,1.0),frost + white);
		vec3 daylight = mix(sun,skyTint, smoothstep(0.0,1.0, y + (haze-0.5)*0.46));
		float sunlight = exp(-length((lens - vec2(0.5 + 0.32 * sin(sunAzimuth),0.38 - sunElevation * 0.45)) * vec2(1.6,1.0))*3.8);
		daylight += sun * (sunStrength * sunlight * 1.55 + 0.22 * halo);
		if (garden > 0.001) {
			for (int i=0;i<3;i++) {
				float layer = float(i);
				float freq = 21.0 + layer * 9.0;
				float x = az * freq + scroll * (0.8 + layer * 0.46);
				float r0 = hash(vec2(mod(floor(x),freq),layer + 13.0));
				float r1 = hash(vec2(mod(floor(x)+1.0,freq),layer + 13.0));
				float edge = mix(r0,r1,fract(x));
				float mountain = y - (0.17 + layer * 0.135 + 0.26 * edge);
				float sunlit = step(r0,r1);
				vec3 cliff = skyTint * (0.45 + 0.24 * sunlit) + sun * (0.21 - 0.065 * layer);
				float mask = smoothstep(-0.002,0.004,mountain) * (1.0 - smoothstep(0.02,0.29,mountain));
				daylight = mix(daylight,cliff,mask * (0.45 + layer*0.14) * azFade);
			}
			float cloud = mist(vec2(ray.x * 5.0 + scroll,ray.y * 12.0 - scroll * 0.44));
			daylight = mix(daylight, sun * 0.96 + vec3(0.08), smoothstep(0.46,0.74,cloud*0.46 + haze*0.54) * 0.56);
		}
		if (frost > 0.001) {
			// Glass chambers breaking into suspended shards.
			vec2 pane = vec2(az * 76.0 + scroll * 1.8, y + 0.09 * sin(az * TAU * 4.0 + scroll));
			float key = hash(vec2(mod(floor(pane.x),76.0),0.0));
			float u = fract(pane.x);
			float cut = pane.y - 0.28 - key*0.36 + u * mix(-0.12,0.12,step(0.5,key));
			float glass = smoothstep(-0.003,0.003,cut) * (1.0-smoothstep(0.0,0.45,cut));
			vec3 ice = mix(vec3(0.12,0.14,0.28),vec3(0.40,0.49,0.70),smoothstep(0.05,0.94,y));
			ice += vec3(0.55,0.47,0.52)*(1.0 - smoothstep(0.15,0.46,y))*haze;
			ice = mix(ice,vec3(0.10,0.12,0.21),glass*azFade*(0.18+0.46*u));
			ice += azFade * (band(cut,0.005) * vec3(0.20,0.25,0.38) + glass * band(u-0.12,0.02) * vec3(0.43,0.12,0.11));
			daylight = mix(daylight,ice,frost);
		}
		if (white > 0.001) {
			// Polar latitude lines below the observatory.
			vec2 chart = ray + vec2(0.18,-0.19);
			float radius = length(chart);
			float spoke = atan(chart.y,chart.x);
			float arc = band(fract(radius*7.0)-0.5,0.019);
			float tick = band(fract(spoke*24.0/TAU)-0.5,0.022);
			vec3 satin = mix(vec3(0.47,0.67,0.92),vec3(0.087,0.20,0.41),smoothstep(0.06,0.92,y));
			satin += vec3(0.77,0.69,0.54)*haze*(0.96-y*0.71);
			satin += vec3(0.26,0.21,0.16)*(0.55 * arc + tick * band(fract(radius * 7.0)-0.5,0.085));
			satin += vec3(0.34,0.27,0.17)*band(radius-0.67,0.004);
			daylight = mix(daylight,satin,white);
		}
		base = mix(base,daylight,soft * lightSky);
	}

	if (auroraStrength > 0.001) {
		float angle = ray.x * 5.3 - ray.y * 3.7 + t * 0.18;
		float arc = y - 0.38 - 0.18 * sin(angle) - 0.09 * sin(angle*2.2 - t*0.2);
		float waves = 0.72 + 0.19*sin(angle*12.0) + 0.09*cos(angle*41.0);
		vec3 silk = mix(vec3(0.12,0.38,0.84),vec3(1.0,0.21,0.43),0.5+0.5*sin(angle+1.4));
		silk = mix(silk,vec3(0.07,0.30,0.58),coldSolitude);
		base += silk * auroraStrength * (exp(-abs(arc)*10.0) * (0.08 + waves * 0.10) + 0.036 * band(arc+0.056,0.008));
		base += vec3(0.98,0.49,0.21) * band(arc+0.026,0.003) * auroraStrength * 0.085 * (1.0 - coldSolitude);
	}
	if (dark * (1.0 - depWin) > 0.01) {
		vec2 st = ray * 59.0;
		vec2 cell = floor(st);
		float id = hash(cell);
		vec2 local = fract(st) - vec2(0.26+0.48*fract(id*41.56),0.26+0.48*fract(id*67.89));
		float twinkle = 0.58 + 0.42 * sin(id * 130.0 + t * (1.0 + id));
		float radius = length(local);
		float dotStar = band(radius,0.082) + 0.08 * band(radius,0.24);
		float glint = webFastSky > 1.5 ? 0.0 : ((band(local.x,0.02)*band(local.y,0.19) + band(local.y,0.02)*band(local.x,0.15)) * step(0.982,id));
		vec3 starHot = mix(vec3(1.0,0.75,0.36),vec3(0.42,0.84,1.0),coldSolitude);
		base += mix(spark,starHot,step(0.94,id)) * (dotStar + 0.36*glint) * step(0.935-night*0.13,id) * dark * (0.22 + night * 0.86) * twinkle;
	}
	if (dark * phase > 0.01) {
		float dial = length(ray - vec2(0.64,0.25));
		float track = band(dial - 0.44,0.002) + band(dial - 0.51,0.003) + band(dial - 0.514,0.0014);
		float astro = atan(ray.y - 0.25,ray.x-0.64);
		float ticks = band(fract(astro*90.0/TAU - scroll)-0.5,0.052) * band(dial - 0.505,0.020);
		base += dark * phase * (spark * track * 0.065 + vec3(0.41,0.22,0.04) * ticks * 0.30);
	}
	float grid = band(fract(ray.x*5.0 + ray.y*4.0 + scroll*0.45) - 0.5,0.006);
	base += mix(gridColor,spark,0.42) * gridStrength * grid * (0.18 + 0.48 * phase) * dark * (1.0-night);
	if (voidCrackStrength > 0.001) {
		float cut = abs(fract(ray.x * 2.7 + ray.y * 0.95 + 0.11 * sin(ray.y * 14.0) + 0.06 * cos(ray.y * 39.0)) - 0.5);
		base = mix(base,vec3(0.98,0.06,0.12),band(cut,0.006)*voidCrackStrength*0.65);
	}
	if (depWin > 0.001) {
		float leftSteps = 0.0;
		leftSteps += smoothstep(111.88, 112.00, t);
		leftSteps += smoothstep(112.83, 112.95, t);
		leftSteps += smoothstep(113.78, 113.90, t);
		leftSteps += smoothstep(114.69, 114.81, t);
		leftSteps += smoothstep(115.64, 115.76, t);
		leftSteps += smoothstep(116.62, 116.74, t);
		float depDrop = clamp(leftSteps / 6.0, 0.0, 1.0);
		vec3 depHoriz = depDrop < 0.5
			? mix(vec3(0.42, 0.49, 0.58), vec3(0.105, 0.145, 0.220), depDrop * 2.0)
			: mix(vec3(0.105, 0.145, 0.220), vec3(0.011, 0.019, 0.042), (depDrop - 0.5) * 2.0);
		vec3 depZen = depDrop < 0.5
			? mix(vec3(0.25, 0.32, 0.42), vec3(0.052, 0.078, 0.135), depDrop * 2.0)
			: mix(vec3(0.052, 0.078, 0.135), vec3(0.004, 0.008, 0.019), (depDrop - 0.5) * 2.0);
		vec3 depNadir = depDrop < 0.5
			? mix(vec3(0.16, 0.21, 0.29), vec3(0.026, 0.042, 0.078), depDrop * 2.0)
			: mix(vec3(0.026, 0.042, 0.078), vec3(0.002, 0.004, 0.011), (depDrop - 0.5) * 2.0);
		vec3 depTop = mix(depHoriz, depZen, smoothstep(0.04, 0.82, dir.y));
		vec3 depSky = mix(depTop, depNadir, smoothstep(0.0, 1.06, y));
		depSky += mix(vec3(0.10, 0.13, 0.18), vec3(0.008, 0.016, 0.038), depDrop) * haze * (1.0 - y * 0.65);
		vec2 depPane = vec2(az * 64.0 + scroll * 1.4, y + 0.06 * sin(az * TAU * 4.0 + scroll));
		float depKey = hash(vec2(mod(floor(depPane.x), 64.0), 7.0));
		float depU = fract(depPane.x);
		float depCut = depPane.y - 0.30 - depKey * 0.32;
		float depGlass = smoothstep(-0.003, 0.003, depCut) * (1.0 - smoothstep(0.0, 0.42, depCut));
		float depDim = 1.0 - depDrop * 0.84;
		depSky = mix(depSky, depNadir * 0.65, depGlass * azFade * (0.18 + 0.36 * depU) * depDim);
		depSky += azFade * band(depCut, 0.004) * mix(vec3(0.16, 0.21, 0.30), vec3(0.025, 0.045, 0.085), depDrop) * depDim;
		float voidStars = smoothstep(0.55, 1.0, depDrop);
		if (voidStars > 0.001) {
			vec2 stD = ray * 59.0;
			vec2 cellD = floor(stD);
			float idD = hash(cellD);
			vec2 localD = fract(stD) - vec2(0.26 + 0.48 * fract(idD * 41.56), 0.26 + 0.48 * fract(idD * 67.89));
			float twD = 0.55 + 0.45 * sin(idD * 130.0 + t * (1.0 + idD));
			float starDotD = band(length(localD), 0.075);
			depSky += vec3(0.45, 0.68, 0.96) * starDotD * step(0.945, idD) * voidStars * 0.22 * twD;
		}
		base = mix(base, depSky, depWin);
	}
	vec3 skyOut = max(base * skyExposure, vec3(0.0));
	if (fogHorizonBlend > 0.001) {
		float horizonBand = smoothstep(-0.42, -0.06, dir.y) * (1.0 - smoothstep(0.14, 0.45, dir.y));
		skyOut = mix(skyOut, fogHorizonColor, horizonBand * fogHorizonBlend);
	}
	COLOR = skyOut;
	}
}
