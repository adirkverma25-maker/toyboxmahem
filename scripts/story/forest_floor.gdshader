shader_type spatial;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_normal : hint_normal, repeat_enable;
uniform sampler2D weave_normal : hint_normal, repeat_enable;
uniform sampler2D soil_normal : hint_normal, repeat_enable;
varying vec3 at;
void vertex(){
	at = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec2 p=at.xz;
	vec2 broad=p*0.058;
	float patch=texture(moss,broad).g;
	float path=abs(p.x-240.0-15.0*sin(p.y*0.067)-7.0*sin(p.y*0.117));
	float track=1.0-smoothstep(0.63,2.82,path+patch*3.0+0.38*sin(p.y*4.0));
	vec2 ground=p*0.45;
	vec2 fabric=p*0.77;
	vec2 gravel=p*0.34;
	vec3 fiber=texture(weave,fabric).rgb;
	vec3 leaves=texture(moss,ground).rgb;
	vec3 dirt=texture(soil,gravel).rgb;
	vec3 base=mix(leaves*vec3(0.36,0.54,0.35),dirt*vec3(0.92,0.61,0.42),track);
	float light=0.68+0.29*sin(p.y*1.6+sin(p.x*1.6)+patch*11.0)+patch;
	ALBEDO=base*light+fiber*vec3(0.04,0.05,0.022);
	NORMAL_MAP=normalize(mix(texture(moss_normal,ground).rgb,texture(soil_normal,gravel).rgb,track)*0.72+texture(weave_normal,fabric).rgb*0.28-0.5)*0.5+0.5;
	NORMAL_MAP_DEPTH=0.86;
	ROUGHNESS=mix(0.91,0.57,track);
}
