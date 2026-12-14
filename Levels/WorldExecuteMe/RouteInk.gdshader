shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying vec3 worldPosition;

void vertex() {
	worldPosition = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float cameraDistance = distance(worldPosition, INV_VIEW_MATRIX[3].xyz);
	float distanceSpan = max(fwidth(cameraDistance) * 1.5, 0.001);
	float fade = 1.0 - smoothstep(58.0 - distanceSpan, 100.0 + distanceSpan, cameraDistance);
	if (fade < 0.005) {
		discard;
	}
	float pixelFootprint = length(fwidth(worldPosition));
	float subpixelAA = clamp(0.18 / max(pixelFootprint, 0.0001), 0.28, 1.0);
	float uvWidth = fwidth(UV.x) + fwidth(UV.y);
	float edgeAA = 1.0;
	if (uvWidth > 0.0005) {
		float edgeDist = min(UV.x, 1.0 - UV.x);
		edgeAA = smoothstep(0.0, max(fwidth(UV.x) * 1.35, 0.001), edgeDist);
	}
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * fade * subpixelAA * edgeAA;
}
