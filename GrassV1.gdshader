shader_type spatial;
render_mode cull_disabled,diffuse_toon,specular_toon;

uniform vec3 color : source_color;
uniform vec3 color2 : source_color;
uniform vec3 wind_color : source_color = vec3(0.5, 0.5, 0.5);
uniform sampler2D noise;
uniform float noise_scale = 20.0;

// Clumping Uniforms
uniform float clump_intensity = 1.5; // How much taller the "clumps" are
uniform float clump_threshold = 0.4; // At what noise level grass starts growing tall

// Wind Uniforms
uniform float wind_speed = 0.5;
uniform float wind_strength = 0.15;
uniform float wind_turbulence = 1.2;

varying vec3 world_pos;
varying float wind_mask;
varying float height_factor; // To pass clumping data to fragment

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	
	// 1. Sample Noise for Clumping
	// We use the same noise but can offset it if you want clumps independent of wind
	float clump_noise = texture(noise, world_pos.xz / noise_scale).r;
	
	// 2. Calculate Height Scaling (The "Clump" logic)
	// We use smoothstep to create distinct areas of tall vs short grass
	height_factor = smoothstep(clump_threshold, 1.0, clump_noise) * clump_intensity;
	
	// Apply height: only affect the top of the grass (where UV.y is low)
	// This stretches the vertex upward based on the clump noise
	float vertical_stretch = (1.0 - UV.y) * height_factor;
	VERTEX.y += vertical_stretch;

	// 3. Wind Logic (Multiplied by height_factor)
	// Taller clumps should catch more wind and sway further
	float wave = sin(TIME * wind_speed + world_pos.x * 0.2 + world_pos.z * 0.2);
	float gust = texture(noise, world_pos.xz / noise_scale + (TIME * wind_speed * 0.2)).r;
	
	float strength_mask = (1.0 - UV.y); 
	// The displacement is now amplified by the clump height
	float displacement = (wave + (gust * wind_turbulence)) * wind_strength * strength_mask * (1.0 + height_factor);
	
	VERTEX.x += displacement;
	VERTEX.z += displacement * 0.3;
	
	wind_mask = gust; 
}

void fragment() {
	vec3 noise_sample = texture(noise, world_pos.xz / noise_scale).rgb;
	
	// Base Colors
	vec3 base_color = mix(color, color2, UV.y);
	
	// Highlight Clumps: Mix in a bit more of color2 (or a third color) for tall grass
	vec3 clump_tint = mix(base_color, color2 * 1.2, height_factor * 0.5);
	
	// Apply Wind Color Shift
	vec3 final_color = mix(clump_tint, clump_tint * wind_color, wind_mask * 0.4);
	
	ALBEDO = final_color;
	//SPECULAR = mix(0.2, 0.5, height_factor);
	//ROUGHNESS = mix(0.8, 0.4, height_factor);
	//if(!FRONT_FACING){
		//NORMAL = -NORMAL;
	//}
	//NORMAL = vec3(0.0, 1.0, 0.0);
	 NORMAL = (MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}



