shader_type spatial;
render_mode cull_disabled;

uniform vec3 floorTint : source_color;
uniform vec3 trimTint : source_color;
uniform float songTime;
uniform float beat;
instance uniform int plaza = 0;
varying vec3 pos;
varying vec3 tint;
varying float top;

void vertex() {
	pos = VERTEX;
	top = NORMAL.y;
	tint = pow(max(COLOR.rgb,vec3(0.0)),vec3(2.2));
}

float rule(float x, float halfWidth, float aa) {
	return 1.0 - smoothstep(max(0.0,halfWidth-aa),halfWidth+aa,abs(x));
}

float periodic(float x, float size) {
	return abs(mod(x + 0.5*size, size) - 0.5*size);
}

void fragment() {
	vec2 p = vec2(pos.x - pos.z, pos.x + pos.z) * 0.70710678;
	float aa = max(0.015,0.48*length(fwidth(pos)));
	float r = length(p);
	float phi = atan(p.y,p.x);
	float paper = smoothstep(0.10,0.43,floorTint.g);
	float etched = 0.0;
	float foil = 0.0;
	float shine = 0.0;
	vec3 brass = vec3(0.80,0.44,0.13);
	vec3 field = floorTint * mix(0.76,0.84,paper);
	vec3 ink = mix(vec3(0.012,0.028,0.08),vec3(0.15,0.18,0.24),paper);
	vec3 trim = mix(trimTint,brass,0.18);
	if (plaza == 3) {
		field = vec3(0.68,0.585,0.435);
		trim = brass;
	} else if (plaza == 6) {
		field = vec3(0.40,0.53,0.71);
		trim = vec3(0.97,0.73,0.34);
	} else if (plaza == 4) {
		field = mix(vec3(0.51,0.385,0.245),vec3(0.24,0.31,0.48),smoothstep(94.14,95.65,songTime));
		trim = vec3(0.99,0.76,0.38);
	} else if (plaza == 7) {
		field = vec3(0.061,0.016,0.070);
		trim = vec3(1.0,0.41,0.24);
	}
	if (top > 0.8) {
		if (plaza == 2 || plaza == 4 || plaza == 6) {
			// Engraved compass, sundial and observatory.
			float radius = plaza == 4 ? 15.0 : 12.0;
			float angle = phi - 0.14;
			float dial = abs(r - radius);
			float sector = periodic(angle,TAU / 24.0) * r;
			float ticks = periodic(angle,TAU / 120.0) * r;
			float outer = rule(dial,0.82,aa);
			etched = 0.58 * outer + 0.16 * rule(periodic(r,4.0),0.035,aa);
			foil = rule(dial-0.88,0.065,aa) + rule(dial-1.22,0.025,aa);
			foil += outer * (rule(sector,0.074,aa) + rule(ticks,0.026,aa)*smoothstep(0.05,0.48,r-radius));
			foil += rule(dial-4.5,0.044,aa) * smoothstep(0.1,1.0,sector) * 0.56;
			float rayLength = abs(cos(angle * 12.0));
			float ray = smoothstep(0.12,0.95,rayLength) * (1.0-smoothstep(8.0,42.0,r));
			field *= 0.86 + 0.14 * ray;
			if (plaza == 4) {
				float orbit = abs(r - 26.0);
				foil += 0.48 * (rule(orbit,0.088,aa) + rule(orbit - 0.47,0.042,aa));
				etched += rule(orbit,0.39,aa) * 0.36;
				float shadowAngle = mix(-1.8,1.7,smoothstep(94.14,95.65,songTime));
				etched += smoothstep(0.97,0.998,cos(phi-shadowAngle)) * 0.28;
				foil += rule(sector,0.033,aa) * step(r,31.4) * 0.47;
			}
			shine = 0.14 + 0.18 * pow(max(0.0,cos(angle-songTime*0.58)),8.0);
		} else if (plaza == 3) {
			// Porcelain quatrefoils around the book beds.
			vec2 tile = mod(p + vec2(2.25),4.5) - 2.25;
			vec2 leaf = abs(tile);
			float rosette = length(leaf - vec2(0.62));
			float edge = max(leaf.x,leaf.y);
			float grout = rule(edge-2.22,0.045,aa);
			float bloom = 1.0 - smoothstep(0.60,0.65,rosette);
			field = mix(field,vec3(0.29,0.49,0.35),0.26*bloom);
			etched = 0.18*grout + 0.10*rule(rosette-0.65,0.038,aa);
			foil = 0.56 * rule(length(tile)-1.76,0.036,aa) + 0.65 * rule(length(tile),0.19,aa);
			shine = 0.08;
		} else if (plaza == 5) {
			vec2 cell = abs(mod(p + 2.9,5.8) - 2.9);
			float cut = max(max(cell.x,cell.y), (cell.x+cell.y)*0.5+0.24);
			etched = 0.45 * rule(cut-2.89,0.048,aa);
			etched += 0.19 * rule(cut-2.70,0.024,aa);
			foil = rule(cell.x-2.66,0.048,aa) * rule(cell.y,0.66,aa) * 0.67;
			field *= 0.90 + 0.10*smoothstep(0.0,2.65,cut);
			shine = 0.12 + 0.2*beat;
		} else if (plaza == 7) {
			float a = atan(p.x,p.y);
			float ripple = r + 3.9*cos(a) - 2.6*cos(2.0*a) + 0.9*cos(3.0*a);
			float pitch = periodic(ripple,9.4);
			float facet = abs(cos(8.0*a + r*0.065));
			field *= 0.72 + 0.43 * facet;
			foil = (rule(pitch,0.055,aa) + 0.38*rule(pitch-0.35,0.032,aa)) * smoothstep(3.0,10.0,r);
			foil *= 0.47;
			shine = 0.12 + 0.04*beat + 0.26*rule(ripple - mod(songTime*5.0,46.0),3.3,aa);
		} else {
			vec2 grid = abs(fract(pos.xz / 4.8) - 0.5) * 4.8;
			etched = 0.32 * rule(min(grid.x,grid.y),0.035,aa);
			foil = rule(length(grid)-0.17,0.038,aa) * 0.52;
			shine = 0.18;
		}
	} else if (abs(top) < 0.5) {
		float h = -pos.y;
		float u = (pos.x+pos.z)*0.71 + (pos.x-pos.z)*0.29;
		float groove = periodic(u,2.45);
		etched = 0.22 * rule(groove,0.09,aa) + 0.32 * rule(h-0.48,0.22,aa);
		field *= mix(0.86,0.31,smoothstep(1.0,16.0,h));
		foil = rule(h-0.22,0.062,aa) + 0.66*rule(h-0.77,0.031,aa);
		foil += 0.39 * rule(groove,0.04,aa) * rule(h-1.8,0.65,aa);
		shine = 0.20;
	}
	float plate = clamp(foil,0.0,1.0);
	ALBEDO = mix(mix(field,ink,clamp(etched,0.0,1.0)),trim,plate*0.78)*tint;
	ROUGHNESS = mix(0.73,0.32,plate);
	METALLIC = 0.042 + 0.53*plate;
	EMISSION = trim * shine * plate + field * 0.028;
}
