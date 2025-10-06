shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

// Water colors
uniform vec4 water_shallow : source_color = vec4(0.0, 0.8, 0.9, 0.8);
uniform vec4 water_deep : source_color = vec4(0.0, 0.2, 0.4, 0.95);
// Renamed for conceptual clarity in a simplified shader
uniform float virtual_depth_scale : hint_range(0.1, 10.0) = 3.0;

// Wave parameters
uniform float wave_speed : hint_range(0.0, 5.0) = 1.0;
uniform float wave_height : hint_range(0.0, 2.0) = 0.3;
uniform float wave_frequency : hint_range(0.1, 10.0) = 2.0;
uniform vec2 wave_direction = vec2(1.0, 0.5);
uniform float wave_chaos : hint_range(0.0, 2.0) = 1.0;

// Foam parameters
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float foam_amount : hint_range(0.0, 1.0) = 0.3;
uniform float foam_cutoff : hint_range(0.0, 1.0) = 0.5;
// Simplified foam depth: now a conceptual value for 'near shore' blend
uniform float foam_nearness : hint_range(0.0, 20.0) = 5.0; 
uniform float foam_noise_scale : hint_range(0.0, 10.0) = 3.0;

// Surface properties
uniform float roughness : hint_range(0.0, 1.0) = 0.02;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.5;

varying vec3 world_pos;
varying float vertex_height;
varying vec2 wave_uv;

// --- Utility Functions (unchanged) ---

vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
    p3 += dot(p3, p3.yzx+33.33);
    return fract((p3.xx+p3.yz)*p3.zy);
}

float noise(vec2 uv) {
    vec2 i = floor(uv);
    vec2 f = fract(uv);
    
    vec2 u = f * f * (3.0 - 2.0 * f);
    
    float a = dot(hash22(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0));
    float b = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
    float c = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
    float d = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
    
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.5 + 0.5;
}

float fbm(vec2 uv) {
    float value = 0.0;
    float amplitude = 0.5;
    mat2 rot = mat2(vec2(cos(0.5), sin(0.5)), vec2(-sin(0.5), cos(0.5)));
    
    for(int i = 0; i < 6; i++) {
        value += amplitude * noise(uv);
        uv = rot * uv * 2.0 + vec2(float(i) * 0.1);
        amplitude *= 0.5;
    }
    
    return value;
}

float voronoi(vec2 uv) {
    vec2 i = floor(uv);
    vec2 f = fract(uv);
    float min_dist = 1.0;
    
    for(int y = -1; y <= 1; y++) {
        for(int x = -1; x <= 1; x++) {
            vec2 neighbor = vec2(float(x), float(y));
            vec2 point = hash22(i + neighbor);
            vec2 diff = neighbor + point - f;
            float dist = length(diff);
            min_dist = min(min_dist, dist);
        }
    }
    return min_dist;
}

// --- Vertex Shader (mostly unchanged) ---

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    
    // Create multiple overlapping wave patterns
    wave_uv = world_pos.xz * wave_frequency;
    vec2 wave_dir_norm = normalize(wave_direction);
    float time_offset = TIME * wave_speed;
    
    // Primary directional waves with variation
    float wave1 = sin(dot(wave_uv, wave_dir_norm) + time_offset + fbm(wave_uv * 0.1) * 2.0);
    float wave2 = sin(dot(wave_uv * 0.7, vec2(-wave_dir_norm.y, wave_dir_norm.x)) + time_offset * 1.4 + fbm(wave_uv * 0.15) * 1.5);
    float wave3 = sin(dot(wave_uv * 1.3, wave_dir_norm * 0.8) - time_offset * 0.8 + fbm(wave_uv * 0.2) * 1.8);
    
    // Add chaotic noise layers
    float chaos1 = fbm(wave_uv * 0.5 + time_offset * 0.3);
    float chaos2 = fbm(wave_uv * 1.2 - time_offset * 0.2);
    float chaos3 = voronoi(wave_uv * 0.8 + time_offset * 0.15) * 2.0 - 1.0;
    
    // Combine everything with varied weights
    float combined_waves = (
        wave1 * 0.25 + 
        wave2 * 0.2 + 
        wave3 * 0.15 + 
        chaos1 * 0.2 * wave_chaos + 
        chaos2 * 0.15 * wave_chaos +
        chaos3 * 0.05 * wave_chaos
    );
    
    vertex_height = combined_waves * wave_height;
    VERTEX.y += vertex_height;
    
    // Calculate normal with proper derivative sampling
    float offset = 0.05;
    vec2 uv_x = wave_uv + vec2(offset, 0.0);
    vec2 uv_z = wave_uv + vec2(0.0, offset);
    
    float h_x = (sin(dot(uv_x, wave_dir_norm) + time_offset + fbm(uv_x * 0.1) * 2.0) * 0.25 +
                 fbm(uv_x * 0.5 + time_offset * 0.3) * 0.2 * wave_chaos) * wave_height;
    float h_z = (sin(dot(uv_z, wave_dir_norm) + time_offset + fbm(uv_z * 0.1) * 2.0) * 0.25 +
                 fbm(uv_z * 0.5 + time_offset * 0.3) * 0.2 * wave_chaos) * wave_height;
    
    vec3 tangent = normalize(vec3(offset, h_x - vertex_height, 0.0));
    vec3 binormal = normalize(vec3(0.0, h_z - vertex_height, offset));
    vec3 calculated_normal = normalize(cross(binormal, tangent));
    
    NORMAL = mix(vec3(0.0, 1.0, 0.0), calculated_normal, normal_strength);
}

// --- Fragment Shader (simplified) ---

void fragment() {
    // 1. Simulate water depth based on world space Y-coordinate.
    // Assumes the water is at Y=0 and anything significantly below is "deep".
    // Adjust the `world_pos.y` sign depending on your model's orientation.
    // If the water plane is at Y=0, then positive Y is above water, negative Y is below.
    // We want 'depth' to be 0 at Y=0 and increase as Y decreases.
    float world_depth = max(0.0, -world_pos.y);
    
    // Depth-based color mixing is now *procedural*
    float depth_blend = 1.0 - exp(-world_depth / virtual_depth_scale);
    vec3 water_color = mix(water_shallow.rgb, water_deep.rgb, depth_blend);
    
    // 2. Foam (based on wave peaks and *nearness* to a conceptual shore)
    float foam_noise = fbm(wave_uv * foam_noise_scale + TIME * wave_speed * 0.2);
    
    // Foam based on 'near shore' (world XZ position) with noise
    // Assumes the 'shore' is near the world origin (0, 0) or simply uses the coordinate.
    // Replace with a more accurate check if you know your terrain layout.
    float distance_to_origin = length(world_pos.xz);
    // Use an inverse distance function to simulate foam near a "shore" or an object.
    float foam_near_factor = 1.0 - smoothstep(0.0, foam_nearness, distance_to_origin); 
    float foam_depth_factor = foam_near_factor * foam_noise;
    
    // Foam based on wave peaks (unchanged)
    float wave_foam = smoothstep(foam_cutoff - 0.2, foam_cutoff + 0.2, 
                                 (vertex_height / wave_height + 1.0) * 0.5);
    float foam_wave_factor = wave_foam * foam_noise * foam_amount;
    
    // Add crest foam (unchanged)
    float crest_foam = smoothstep(0.7, 0.9, (vertex_height / wave_height + 1.0) * 0.5);
    crest_foam *= pow(foam_noise, 2.0) * 0.5;
    
    // Combine foam factors
    float foam = clamp(foam_depth_factor + foam_wave_factor + crest_foam, 0.0, 1.0);
    
    // 3. Output
    vec3 foam_varied = foam_color.rgb * (0.9 + foam_noise * 0.2);
    vec3 final_color = mix(water_color, foam_varied, foam);
    
    ALBEDO = final_color;
    ROUGHNESS = mix(roughness, roughness * 2.0, foam);
    METALLIC = metallic;
    
    // Transparency is now procedural based on the world depth
    float alpha = mix(water_deep.a, water_shallow.a, 1.0 - depth_blend);
    ALPHA = mix(alpha, 1.0, foam * 0.5);
}