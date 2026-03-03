shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert,shadows_disabled;

uniform sampler2D alphatexture : source_color;
uniform vec4 leavesColor : source_color;
uniform vec4 topColor : source_color; 
uniform float alphathreshold : hint_range(0.0, 1.0) = 0.1;

// Video Techniques
uniform float offsetScale : hint_range(0.0, 5.0) = 1.0; 
uniform float effectBlend : hint_range(0.0, 1.0) = 1.0;
uniform float inflate : hint_range(-1.0, 1.0) = 0.0;
uniform float randomRotationStrength : hint_range(0.0, 6.28) = 1.5;

// The "Follow" Fixes
uniform float depth_offset : hint_range(0.0, 1.0) = 0.2; // Pushes billboards back to hide flat edges
uniform float face_camera_ratio : hint_range(0.0, 1.0) = 0.8; // 1.0 = Paper look, 0.8 = Volumetric look

// Wind
uniform sampler2D windNoise;
uniform float windSpeed : hint_range(0.0, 2.0) = 0.5;
uniform float windStrength : hint_range(0.0, 1.0) = 0.1;

float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

void vertex() {
	float quad_id = float(VERTEX_ID / 4);
	float random_angle = hash(quad_id) * randomRotationStrength;
	
	vec2 remappedUV = (UV * 2.0 - 1.0);
	
	// Apply Random Rotation
	float cos_r = cos(random_angle);
	float sin_r = sin(random_angle);
	mat2 rot = mat2(vec2(cos_r, -sin_r), vec2(sin_r, cos_r));
	remappedUV = rot * remappedUV;
	
	// Wind
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float noise = texture(windNoise, world_pos.xz * 0.2 + TIME * windSpeed).r;
	float wind_jitter = (noise - 0.5) * windStrength;
	
	// SOFT FOLLOW LOGIC:
	// We mix the "Pure Billboard" look with the "Original Mesh" look
	// Z is shifted by the depth_offset to create a sense of volume
	vec3 billboard_v3 = vec3(remappedUV.x, -remappedUV.y, -depth_offset);
	billboard_v3.xy += wind_jitter;

	// Transform to World Space
	vec3 world_offset = (INV_VIEW_MATRIX * vec4(billboard_v3, 0.0)).xyz;
	world_offset = normalize(world_offset) * offsetScale;
	
	// Apply Inflation
	vec3 inflation_offset = NORMAL * inflate;
	vec3 final_offset = world_offset + inflation_offset;
	
	// Use the face_camera_ratio to reduce the "robotic" camera following
	VERTEX = mix(VERTEX, VERTEX + final_offset, effectBlend * face_camera_ratio);
}

void fragment() {
	// Simple Gradient
	float gradient = smoothstep(0.0, 1.0, UV.y);
	vec3 finalColor = mix(topColor.rgb, leavesColor.rgb, gradient);
	
	ALBEDO = finalColor;
	vec4 tex = texture(alphatexture, UV);
	ALPHA = tex.r; 
	ALPHA_SCISSOR_THRESHOLD = alphathreshold;
}