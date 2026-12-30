shader_type spatial;
// The plains: three scanned grounds mixed by noise, so no two metres look the same and nothing tiles.
// Vertex colour says what belongs where: r = packed dirt road, g = grass, b = gravel, a = ploughed soil.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool rich = true;
uniform vec4 pond = vec4(-49., -24., 6.5, 5.); // x, z, radii
uniform float level = -.16;
uniform float rain = 0.;   // 0 dry, 1 soaked: puddles fill as it rises
uniform vec3 sky : source_color = vec3(.5, .55, .62);
uniform vec4 tractor = vec4(-37.6, -8.4, -30.4, -2.7); // the way it came: from, to
varying vec3 world;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	TANGENT = normalize(vec3(1., 0., 0.) - NORMAL * NORMAL.x);
	BINORMAL = cross(NORMAL, TANGENT);
}

float web(vec2 p, float t){
	// caustics: the bright lines light makes when ripples focus it on the bottom
	float a = texture(noise, p*.21 + vec2(t*.013, t*.009)).r, b = texture(noise, p*.27 - vec2(t*.011, -t*.014)).r;
	return pow(1. - clamp(abs(a - b) * 5.5, 0., 1.), 5.);
}

void fragment(){
	vec2 p = world.xz;
	float n1 = texture(noise, p/61.).r, n2 = texture(noise, p/13.7 + .37).r, n3 = texture(noise, p/3.1).r;
	float road = smoothstep(.36, .62, COLOR.r + (n2-.5)*.55 + (n3-.5)*.25);
	float gravel = smoothstep(.40, .56, COLOR.b + (n3-.5)*.9);
	float soil = smoothstep(.40, .60, COLOR.a + (n3-.5)*.6);
	float green = smoothstep(.34, .66, COLOR.g + (n1-.5)*1.1 + (n2-.5)*.9);
	vec2 q = p + (vec2(n2, n1)-.5)*1.4;
	vec3 s = mix(texture(sand, q/3.6).rgb, texture(sand, q.yx/8.3+.4).rgb, smoothstep(.35, .65, n2));
	vec3 g = mix(texture(grass, q/3.1).rgb, texture(grass, q.yx/7.1).rgb, smoothstep(.4, .6, n1*.5+n2*.5));
	float sl = dot(s, vec3(.33)), gl = dot(g, vec3(.33));
	// clay to ochre; straw to rust
	vec3 clay = mix(vec3(.36, .125, .045), vec3(.58, .245, .080), smoothstep(.25, .75, n1*.6+n2*.4)) * (.40 + sl*1.75);
	vec3 straw = mix(vec3(.42, .225, .062), vec3(.36, .135, .035), smoothstep(.38, .66, n1)) * (.36 + gl*4.0);
	vec3 col = mix(clay, straw, green);
	float rough = mix(.90, .97, green);
	// ruts worn into the road, pale dust on the crown between them
	float rut = 0.;
	if (abs(p.y) < 3.2) rut = smoothstep(.38, .0, abs(abs(p.y + sin(p.x*.17)*.25) - .95)) * road;
	col = mix(col, vec3(.50, .255, .110) * (.50 + sl*1.25), road);
	col *= 1. - .30*rut;
	rough = mix(rough, .78, road);
	// the tractor's tread, pressed in from the road to where it stands
	vec2 ta = tractor.xy, tb = tractor.zw - ta, tp = p - ta;
	float along = clamp(dot(tp, tb)/dot(tb, tb), 0., 1.);
	float side = dot(tp - tb*along, normalize(vec2(-tb.y, tb.x)));
	float tyre = 0.;
	if (abs(side) < 1.3 && along > 0. && along < 1.) {
		float across = (abs(side) - .82) / .19;
		tyre = smoothstep(1., .75, abs(across)) * (.35 + .65*smoothstep(-.2, .5, sin(along*length(tb)*20. + abs(across)*3.2)));
		col *= 1. - .48*tyre;
	}
	// furrows run east to west, one every 0.9 m
	float f = sin(p.y * 6.98 + (n3-.5)*.9);
	col = mix(col, mix(vec3(.17, .070, .030), vec3(.36, .165, .072), f*.5+.5) * (.55 + sl*1.1), soil);
	vec3 st = texture(stone, p/2.2).rgb;
	col = mix(col, st * vec3(1.55, 1.12, .82), gravel);
	vec3 n = vec3(.5, .5, 1.);
	if (rich) {
		n = mix(texture(sand_n, q/3.6).rgb, texture(grass_n, q/3.1).rgb, green*(1.-road));
		n = mix(n, texture(stone_n, p/2.2).rgb, gravel);
		n.y += cos(p.y * 6.98 + (n3-.5)*.9) * .30 * soil * (1.-gravel);
		n.y += rut * .10 * sign(p.y);
	}
	// wet banks and the pond floor
	float r = length((p - pond.xy) / pond.zw);
	float wet = smoothstep(level + .20, level - .02, world.y + (n3-.5)*.10) * step(r, 1.35);
	col *= mix(vec3(1.), vec3(.46, .44, .42), wet);
	rough = mix(rough, .28, wet);
	float under = smoothstep(level, level - .12, world.y) * step(r, 1.2);
	col = mix(col, col*vec3(.62, .86, .78), under);
	if (under > 0. && rich) col += vec3(.62, .60, .40) * web(p*3., TIME) * under * .55;
	if (rain > .01) {
		// soaked earth goes dark; water stands in the ruts, the furrows and the low spots
		float low = n2*.62 + n1*.38 - .10*rut - .06*soil*(1.-(f*.5+.5)) + .03*gravel + .05*green;
		float pool = smoothstep(.0, .035, mix(.30, .445, rain) - low) * smoothstep(.985, .998, normalize(cross(dFdy(world), dFdx(world))).y) * step(1.35, r);
		col *= mix(1., .55, rain);
		rough = mix(rough, .52, rain);
		if (pool > .01) {
			vec2 rip = vec2(0.);
			if (rich) {
				for (int k = 0; k < 2; k++) {
					vec2 g2 = p*(1.7 + float(k)*.9) + float(k)*7.3, id = floor(g2), c = fract(g2) - .5;
					float h1 = fract(sin(dot(id, vec2(127.1, 311.7)))*43758.5), tt = fract(TIME*.9 + h1);
					float dd = length(c - (vec2(h1, fract(h1*17.3)) - .5)*.4);
					rip += normalize(c + .001) * sin((dd - tt*.5)*44.) * exp(-abs(dd - tt*.5)*16.) * (1.-tt) * .16;
				}
			}
			vec3 up = normalize(vec3(rip.x, 1., rip.y)), eye = normalize(world - CAMERA_POSITION_WORLD);
			float fres = .05 + .95*pow(1. - max(dot(-eye, up), 0.), 4.);
			col = mix(col, col*.35, pool);
			rough = mix(rough, .06, pool);
			n = mix(n, vec3(.5 + rip.x*.5, .5 + rip.y*.5, 1.), pool);
			EMISSION = sky * fres * pool * .85;
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = .25;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.15;
	AO = 1. - .35*soil*(.5-.5*f) - .25*rut;
	AO_LIGHT_AFFECT = .3;
}
