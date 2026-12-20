shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float relative_contrast_threshold : hint_range(0.02, 0.2) = 0.075;
uniform float absolute_contrast_threshold : hint_range(0.005, 0.1) = 0.025;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);


void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec3 center = texture(screen_texture, uv).rgb;
	float luma_center = dot(center, LUMA);
	float luma_north = dot(texture(screen_texture, uv + vec2(0.0, -pixel.y)).rgb, LUMA);
	float luma_south = dot(texture(screen_texture, uv + vec2(0.0, pixel.y)).rgb, LUMA);
	float luma_west = dot(texture(screen_texture, uv + vec2(-pixel.x, 0.0)).rgb, LUMA);
	float luma_east = dot(texture(screen_texture, uv + vec2(pixel.x, 0.0)).rgb, LUMA);

	float luma_min = min(luma_center, min(min(luma_north, luma_south), min(luma_west, luma_east)));
	float luma_max = max(luma_center, max(max(luma_north, luma_south), max(luma_west, luma_east)));
	float contrast = luma_max - luma_min;
	float threshold = max(absolute_contrast_threshold, luma_max * relative_contrast_threshold);
	if (contrast < threshold) {
		COLOR = vec4(center, 1.0);
	} else {
		float luma_north_west = dot(texture(screen_texture, uv + vec2(-pixel.x, -pixel.y)).rgb, LUMA);
		float luma_north_east = dot(texture(screen_texture, uv + vec2(pixel.x, -pixel.y)).rgb, LUMA);
		float luma_south_west = dot(texture(screen_texture, uv + vec2(-pixel.x, pixel.y)).rgb, LUMA);
		float luma_south_east = dot(texture(screen_texture, uv + vec2(pixel.x, pixel.y)).rgb, LUMA);

		vec2 direction = vec2(
			-((luma_north_west + luma_north_east) - (luma_south_west + luma_south_east)),
			(luma_north_west + luma_south_west) - (luma_north_east + luma_south_east)
		);
		float direction_reduce = max(
			(luma_north_west + luma_north_east + luma_south_west + luma_south_east) * 0.03125,
			0.0078125
		);
		float inverse_minimum = 1.0 / (min(abs(direction.x), abs(direction.y)) + direction_reduce);
		direction = clamp(direction * inverse_minimum, vec2(-8.0), vec2(8.0)) * pixel;

		vec3 edge_a = 0.5 * (
			texture(screen_texture, uv + direction * (1.0 / 3.0 - 0.5)).rgb
			+ texture(screen_texture, uv + direction * (2.0 / 3.0 - 0.5)).rgb
		);
		vec3 edge_b = edge_a * 0.5 + 0.25 * (
			texture(screen_texture, uv + direction * -0.5).rgb
			+ texture(screen_texture, uv + direction * 0.5).rgb
		);
		float luma_edge_b = dot(edge_b, LUMA);
		vec3 result = edge_b;
		if (luma_edge_b < luma_min || luma_edge_b > luma_max) {
			result = edge_a;
		}
		COLOR = vec4(result, 1.0);
	}
}
