shader_type spatial;
varying vec2 p;
void vertex(){ p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
float hash(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 q){
	vec2 i=floor(q),f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	float n=noise(p*.16)+.42*noise(p*.54)+.17*noise(p*4.);
	float river=abs(p.x-mix(31.5,27.+3.*sin(p.y*.105),smoothstep(8.,23.,abs(p.y))));
	float rail=abs(p.x+28.);
	vec3 grass=mix(vec3(.039,.115,.055),vec3(.32,.46,.13),clamp(n*.73+.24*sin(p.y*.07),0.,1.));
	float lane=min(abs(length(p)-36.),min(abs(p.y-2.*sin(p.x*.17)),abs(p.x-4.*sin(p.y*.09))));
	vec3 color=mix(grass,vec3(.57,.39,.19),1.-smoothstep(1.,3.4,lane+n));
	color=mix(color,vec3(.76,.48,.19),1.-smoothstep(18.,33.,distance(p,vec2(49,47))+4.*n));
	color=mix(color,vec3(.45,.38,.25),1.-smoothstep(3.,6.,river+n));
	color=mix(color,vec3(.23,.19,.14),1.-smoothstep(2.4,5.,rail+n));
	float city=max(abs(p.x),abs(p.y));
	float street=min(abs(abs(p.x)-10.),abs(abs(p.y)-10.));
	vec3 tile=vec3(.39,.36,.32)*(.9+.1*step(.04,min(fract(p.x),fract(p.y))));
	vec3 road=mix(vec3(.105,.12,.14),vec3(.96,.72,.33),float(street<.073 && fract((p.x+p.y)*.4)<.55));
	color=mix(color,mix(road,tile,smoothstep(2.,2.1,street)),1.-smoothstep(21.,27.,city+2.*n));
	ALBEDO=color*(.83+.24*n+.085*hash(floor(p*35.)));
	ROUGHNESS=.88;
}
