shader_type canvas_item;
render_mode unshaded;

uniform float night;
uniform float core_light;
uniform float horizon;
uniform vec2 pilot;
uniform vec2 lamps[32];
uniform int lamp_count;
uniform int glow_count;

void fragment() {
	vec2 p = floor(UV * vec2(1280.0, 720.0));
	float depth = smoothstep(horizon + 2.0, horizon + 143.0, p.y);
	float shadow = mix(night * 0.33, 0.70 - 0.40 * core_light, depth);
	float hole = 1.0 - smoothstep(79.0, 205.0, length(p - pilot));
	for (int i = 0; i < lamp_count; i++) {
		float dist = length(p - lamps[i]);
		float glow = i >= lamp_count - glow_count ? 0.62 * (1.0 - smoothstep(12.0, 85.0, dist))
			: 1.0 - smoothstep(31.0, 145.0, dist);
		hole = max(hole, glow);
	}
	COLOR = vec4(0.016, 0.026, 0.094, shadow * (1.0 - hole));
}
