shader_type spatial;

uniform vec4 glaze : source_color = vec4(0.43,0.52,0.44,1.0);
uniform float size_m = 0.18;
varying vec3 world;
varying vec3 axis;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p){
	vec3 p3 = fract(vec3(p.xyx)*0.1031);
	p3 += dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}

float dirt(vec2 p){
	vec2 a = floor(p);
	vec2 b = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),b.x),b.y);
}

void fragment(){
	vec2 uv = axis.y > 0.5 ? world.xz : vec2(axis.x > 0.5 ? world.z : world.x,world.y);
	vec2 p = uv / size_m;
	float id = hash(floor(p));
	vec2 border = abs(fract(p)-0.5);
	float edge = 0.5-max(border.x,border.y);
	float grit = dirt(uv*95.0);
	float stain = dirt(uv*3.2)*0.72 + grit*0.28;
	float streak = smoothstep(0.53,0.85,dirt(uv*vec2(24,2))*0.65+stain*0.35);
	float chip = step(edge+0.48,grit*0.45+stain*0.32)*step(0.68,id);
	float seam = smoothstep(0.005,0.021+fwidth(p.x)*0.25,edge);
	vec3 tile = glaze.rgb*(0.8+0.32*id)*(1.05-0.45*stain);
	if(id < 0.035) tile *= vec3(1.25,0.93,0.64);
	ALBEDO = mix(vec3(0.036,0.032,0.021),tile,seam*(1.0-chip));
	ALBEDO *= 1.0-0.42*streak-0.22*(1.0-smoothstep(0.0,0.65,world.y));
	ROUGHNESS = 0.54+0.34*stain;
}
