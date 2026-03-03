shader_type spatial;
// Step 4: [00:11:43] Disable culling to see both sides and use Toon lighting
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 grass_top_color : source_color = vec3(0.2, 0.8, 0.3);
uniform vec3 grass_bottom_color : source_color = vec3(0.05, 0.2, 0.05);

// Step 5: [00:13:41] Synchronized Wind and Displacement Noise
uniform sampler2D displacement_noise; 
uniform float wind_speed : hint_range(0.0, 2.0) = 0.5;
uniform float wind_strength : hint_range(0.0, 1.0) = 0.15;
uniform float shadow_lumpiness : hint_range(0.0, 1.0) = 0.3;

varying float v_mask;
varying vec3 v_world_pos;

void vertex() {
	v_mask = COLOR.r;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float noise = texture(displacement_noise, v_world_pos.xz * 0.1 + TIME * wind_speed).r;
	float height_factor = pow(1.0 - UV.y, 2.0);
	VERTEX.x += (noise - 0.5) * wind_strength * height_factor * v_mask;
	VERTEX.z += (noise - 0.5) * wind_strength * height_factor * v_mask;
	if (v_mask < 0.05) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	// Step 4: [00:12:00] Color Blending
	// Creates the gradient from dark roots to bright tips
	vec3 base_color = mix(grass_bottom_color, grass_top_color, 1.0 - UV.y);
	ALBEDO = base_color;
	float noise_val = texture(displacement_noise, v_world_pos.xz * 0.1 + TIME * wind_speed).r;
	vec3 normal_tilt = vec3((noise_val - 0.5) * shadow_lumpiness, 1.0, (noise_val - 0.5) * shadow_lumpiness);
	NORMAL = normalize(normal_tilt);
	ROUGHNESS = 1.0;
}