shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform vec3 color : source_color;
uniform bool pine=false;
uniform float sway=0.08;
varying float light;
void vertex(){
	vec3 p=VERTEX;
	float wind=sin(dot(p.xz,vec2(0.75,0.23))+TIME*1.6)+sin(TIME*3.4+p.z*2.7+p.x*1.5)*0.29;
	VERTEX.xz+=vec2(1.0,0.62)*wind*sway*UV.y;
	light=0.73+0.2*sin(p.x*3.0+p.z*2.0)+0.16*sin(p.y+p.x*0.67);
	NORMAL=normalize(vec3(NORMAL.x*0.32,0.65,NORMAL.z*0.32));
}
void fragment(){
	if (pine) {
		float lateral = abs(UV.x-0.5)*2.0;
		float along = 1.0-UV.y;
		float teeth = fract((along-lateral*0.18)*19.0);
		float width = 1.0-abs(along-0.56)*1.25;
		if(lateral > width*(0.43+0.64*teeth)) discard;
	}
	vec3 tint=mix(color*vec3(0.37,0.5,0.48),color*vec3(1.4,1.22,0.87),UV.y);
	ALBEDO=tint*light;
	ROUGHNESS=0.87;
	BACKLIGHT=ALBEDO*0.37;
}
