shader_type spatial;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 soil_color : source_color = vec3(.43,.39,.29);
uniform float road_width = 3.5;
uniform float winding = 0.0;
varying vec3 ground_position;
void vertex() {
	ground_position = VERTEX;
}
void fragment() {
	vec2 p = ground_position.xz;
	float center = winding * (sin(p.y * .075) + .42 * sin(p.y * .17));
	float distance_to_center = abs(p.x - center);
	float irregularity = sin(p.y * 1.71) * .17 + sin(p.y * .43) * .3;
	float lane = 1.0 - smoothstep(road_width - .7, road_width + .8, distance_to_center + irregularity);
	float soil = texture(dirt, p / 8.3).r;
	float road = texture(gravel, vec2((p.x-center)/7.0+.5,p.y/7.0)).r;
	float variation = .91 + .09 * sin(p.x*.22+p.y*.26)*cos(p.y*.351);
	ALBEDO = mix(soil_color * soil, vec3(.56,.51,.43)*road, lane)*variation;
	ROUGHNESS = mix(.98,.85,lane);
}
