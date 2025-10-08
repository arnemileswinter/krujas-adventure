shader_type spatial;
// Texture uniforms
uniform sampler2D heightmap : filter_nearest, repeat_disable;
uniform sampler2D sand;  // flat lands below 0
uniform sampler2D grass; // flat land above 0
uniform sampler2D dirt;  // sloped land above 0
uniform sampler2D rock;  // very sloped land
uniform sampler2D snow;  // flat land above 5

uniform float scale_sand = 1.0;
uniform float scale_grass = 1.0;
uniform float scale_dirt = 1.0;
uniform float scale_rock = 1.0;
uniform float scale_snow = 1.0;

// Height range
uniform float height_min = 0.0;
uniform float height_max = 10.0;
// Height thresholds
const float SAND_HEIGHT_THRESHOLD = 1.0;  // Below this = sand
const float SNOW_HEIGHT_START = 7.0;      // Start blending to snow
const float SNOW_HEIGHT_END = 8.0;        // Fully snow
// Slope thresholds (based on normal.y) - ADJUSTED for more rock/dirt
const float STEEP_SLOPE_START = 0.85;     // Start showing dirt (was 0.7 - now more sensitive)
const float STEEP_SLOPE_FULL = 0.7;       // Fully dirt (was 0.5)
const float VERY_STEEP_START = 0.7;       // Start showing rock (was 0.5)
const float VERY_STEEP_FULL = 0.5;        // Fully rock (was 0.3)
// Normal calculation scale
const float NORMAL_CALC_SCALE = 2.0;
varying vec3 world_normal;
varying float world_height;

void vertex() {
	float h = texture(heightmap, UV).r;
	VERTEX.y = mix(height_min, height_max, h);
	world_height = VERTEX.y;
	vec2 texel_size = 1.0 / vec2(textureSize(heightmap, 0));
	float h_right = texture(heightmap, UV + vec2(texel_size.x, 0.0)).r;
	float h_left = texture(heightmap, UV - vec2(texel_size.x, 0.0)).r;
	float h_up = texture(heightmap, UV + vec2(0.0, texel_size.y)).r;
	float h_down = texture(heightmap, UV - vec2(0.0, texel_size.y)).r;
	h_right = mix(height_min, height_max, h_right);
	h_left = mix(height_min, height_max, h_left);
	h_up = mix(height_min, height_max, h_up);
	h_down = mix(height_min, height_max, h_down);
	vec3 tangent_x = normalize(vec3(NORMAL_CALC_SCALE, h_right - h_left, 0.0));
	vec3 tangent_z = normalize(vec3(0.0, h_up - h_down, NORMAL_CALC_SCALE));
	vec3 calculated_normal = normalize(cross(tangent_z, tangent_x));
	world_normal = normalize((MODEL_MATRIX * vec4(calculated_normal, 0.0)).xyz);
	NORMAL = calculated_normal;
}
void fragment() {
	// Sample textures with configurable tiling
	vec3 sand_color = texture(sand, UV * scale_sand).rgb;
	vec3 grass_color = texture(grass, UV * scale_grass).rgb;
	vec3 dirt_color = texture(dirt, UV * scale_dirt).rgb;
	vec3 rock_color = texture(rock, UV * scale_rock).rgb;
	vec3 snow_color = texture(snow, UV * scale_snow).rgb;
	float slope = world_normal.y;
	// Constants for sand-grass transition
	const float SAND_GRASS_BLEND_RANGE = 0.5; // Transition zone width
	// Start with base texture based on height with smooth sand/grass transition
	vec3 base_color;
	float sand_grass_blend = smoothstep(
		SAND_HEIGHT_THRESHOLD - SAND_GRASS_BLEND_RANGE,
		SAND_HEIGHT_THRESHOLD + SAND_GRASS_BLEND_RANGE,
		world_height
	);
	if (world_height < SNOW_HEIGHT_START) {
		// Below snow height: blend between sand and grass
		base_color = mix(sand_color, grass_color, sand_grass_blend);
	} else {
		// Above snow height: blend grass to snow
		// First get the sand/grass mix
		vec3 sand_grass_mix = mix(sand_color, grass_color, sand_grass_blend);
		// Then blend to snow
		float snow_blend = smoothstep(SNOW_HEIGHT_START, SNOW_HEIGHT_END, world_height);
		base_color = mix(sand_grass_mix, snow_color, snow_blend);
	}
	// Blend with slope-based textures for terrain above sand threshold
	// Use the same blend factor to gradually introduce dirt
	if (sand_grass_blend > 0.0) {
		// Grass/snow -> dirt on moderate slopes
		float dirt_blend = smoothstep(STEEP_SLOPE_START, STEEP_SLOPE_FULL, slope);
		base_color = mix(base_color, dirt_color, dirt_blend * sand_grass_blend);
	}
	// Rock on very steep slopes (applies everywhere including below threshold)
	float rock_blend = smoothstep(VERY_STEEP_START, VERY_STEEP_FULL, slope);
	base_color = mix(base_color, rock_color, rock_blend);
	ALBEDO = base_color;
}