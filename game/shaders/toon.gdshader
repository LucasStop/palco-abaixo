shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

// Luz em 4 níveis, DESIGN.md §3.
uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable, hint_default_white;
// Blocos da fase: a textura se repete a cada `tile` metros, na face que olha para fora.
// Pelo espaço do próprio bloco, para não escorregar quando ele se move.
uniform bool tiled = false;
uniform float tile = 2.0;
uniform sampler2D side_texture : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec3 ambient : source_color = vec3(0.72, 0.74, 0.86);
uniform float ambient_energy = 0.6;
const float LEVELS = 4.0;
varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 paint = texture(albedo_texture, UV).rgb;
	if (tiled) {
		vec3 n = abs(facing);
		if (n.y > 0.5) {
			paint = texture(albedo_texture, local.xz / tile).rgb;
		} else {
			vec2 at = n.x > 0.5 ? local.zy : local.xy;
			paint = texture(side_texture, vec2(at.x, -at.y) / tile).rgb;
		}
	}
	ALBEDO = color * paint;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * ambient * ambient_energy;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += clamp(floor(lit * LEVELS + 0.5) / LEVELS, 0.0, 1.0) * LIGHT_COLOR / PI;
}
