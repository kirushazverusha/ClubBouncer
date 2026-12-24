shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color;
uniform bool spot = false;
void fragment() {
	ALBEDO = tint;
	float mask = 1.0-smoothstep(0.13,0.50,length(UV-0.5));
	float edge = abs(dot(NORMAL,VIEW));
	ALPHA = spot ? mask*0.68 : (0.018+0.12*edge*edge)*(1.0-0.68*UV.y);
}
