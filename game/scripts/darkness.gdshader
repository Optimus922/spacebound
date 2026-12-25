shader_type canvas_item;
render_mode unshaded;

uniform float night;
uniform float horizon;
uniform vec2 pilot;
uniform vec2 lamps[32];
uniform int lamp_count;

void fragment() {
	vec2 p = floor(UV * vec2(640.0, 360.0));
	float depth = smoothstep(horizon + 2.0, horizon + 143.0, p.y);
	float shadow = mix(night * 0.33, 0.82, depth);
	float hole = 1.0 - smoothstep(65.0, 177.0, length(p - pilot));
	for (int i = 0; i < lamp_count; i++) {
		hole = max(hole, 1.0 - smoothstep(31.0, 145.0, length(p - lamps[i])));
	}
	COLOR = vec4(0.016, 0.026, 0.094, shadow * (1.0 - hole));
}
