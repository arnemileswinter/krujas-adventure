shader_type spatial;
//render_mode cull_disabled;
render_mode unshaded, depth_test_disabled;
// Texture uniforms
uniform sampler2D heightmap : filter_nearest, repeat_disable;
// Height range
uniform float height_min = 0.0;
uniform float height_max = 10.0;

uniform vec3 dirt_low : source_color = vec3(0.0);
uniform vec3 dirt_high : source_color = vec3(1.0);
uniform vec3 fade : source_color = vec3(0.0);

instance uniform int edge_idx = 0;

varying vec3 v;

void vertex() {
	v = VERTEX;
	if(UV.y < 0.001){
		if (edge_idx == 0) {
			v.z -= texture(heightmap, vec2(1.0,1.0-UV.x)).r * abs(height_max - height_min);
		}
		if (edge_idx == 1) {
			v.z -= texture(heightmap, vec2(UV.x,1.0)).r * abs(height_max - height_min);
		}
	}
	v.z += (height_max - height_min)/4.0;
	v.z = min(v.z, 0);
	VERTEX = v;
}

void fragment() {
    // 1. Calculate world-space coordinates
    vec4 unproj = INV_VIEW_MATRIX * vec4(VERTEX, 1.0);
	float brightness = 0.0;

	if (edge_idx == 1) {
		float x = unproj.x;
	    float y = unproj.y;
		float threshold = 0.5;
	    float horizontal_ripple = sin(x * 1.5) * 0.5;
	    float pattern_input = y * 3.0 + horizontal_ripple;
	    float stepped_value = fract(pattern_input);
	    brightness = step(threshold, stepped_value);

	} else if (edge_idx == 0) {
		float x = unproj.z;
	    float y = unproj.y;
		float threshold = 0.5;
	    float horizontal_ripple = sin(x * 1.5) * 0.5;
	    float pattern_input = y * 3.0 + horizontal_ripple;
	    float stepped_value = fract(pattern_input);
	    brightness = step(threshold, stepped_value);
	}
	ALBEDO = mix(fade, mix(dirt_low, dirt_high, brightness), 1.0 - UV.y);
}