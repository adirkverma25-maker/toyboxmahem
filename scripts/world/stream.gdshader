shader_type spatial;
uniform vec3 deep : source_color = vec3(.025,.18,.16);
uniform vec3 foam : source_color = vec3(.57,.88,.76);
uniform float flow = 1.;
varying vec2 p;
void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
void fragment(){
	float t = TIME * flow;
	float a = abs(p.x)-34.;
	float current = sin(p.y*6. + t*1.6 + sin(p.x*4. + t)) + .45*sin(p.y*13. + p.x*3. - t*2.);
	float ripple = sin(a*12. + current*1.6 + t);
	float bank = smoothstep(1.5,2.78,abs(a) + .17*ripple);
	float sparkle = smoothstep(1.04,1.43,current) * smoothstep(.55,1.,ripple);
	ALBEDO = mix(deep,foam,.14 + .29*bank + .52*sparkle + .055*current);
	NORMAL_MAP = vec3(.5+.065*ripple,.5+.075*current,1.);
	ROUGHNESS = .24;
}
