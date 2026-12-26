shader_type spatial;
render_mode unshaded, shadows_disabled;

// Mar em faixas chapadas que andam em passos, como o resto da imagem.
uniform vec3 deep : source_color = vec3(0.106, 0.541, 0.612);
uniform vec3 shallow : source_color = vec3(0.243, 0.69, 0.725);
uniform vec3 foam : source_color = vec3(1.0, 0.98, 0.941);
uniform bool still = false;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = floor(place.xz * 8.0) / 8.0;
	float time = still ? 0.0 : floor(TIME * 5.0) / 5.0;
	float wave = sin(at.y * 1.7 + sin(at.x * 0.55 + time * 0.5) * 1.3 - time * 0.8);
	float crest = sin(at.x * 1.9 + at.y * 0.7) + sin(at.x * 0.6 - time * 0.4);
	ALBEDO = wave > 0.94 && crest > 0.5 ? foam : (wave > 0.1 ? shallow : deep);
}
