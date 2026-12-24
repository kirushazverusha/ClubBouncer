shader_type spatial;
render_mode unshaded;
void fragment() {
	vec2 tile = UV * vec2(40.0,20.0);
	vec2 cell = floor(tile);
	float seed = fract(sin(dot(cell,vec2(4.71,23.82))) * 981.3);
	float sweep = sin(cell.x*0.63 + TIME*1.5 + seed*1.4 + cell.y*0.31);
	vec3 hue = mix(vec3(0.32,0.69,1.0),vec3(1.0,0.5,0.26),seed);
	vec2 rim = abs(fract(tile)-0.5);
	float face = 1.0-smoothstep(0.42,0.5,max(rim.x,rim.y));
	ALBEDO = vec3(0.055) + face * (hue*(0.18+0.42*seed) + vec3(1.4)*pow(max(sweep,0.0),10.0));
}
