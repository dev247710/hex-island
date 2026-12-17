shader_type canvas_item;
render_mode unshaded;
uniform sampler2D coast : filter_linear, repeat_disable;
varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float swell(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1)),t.x),t.y);
}

// Scattered four-point glints over sunlit wave crests.
float glint(vec2 p, float t) {
	vec2 tile = floor(p / 93.);
	float seed = hash(tile);
	vec2 d = abs(mod(p,93.) - 23. - 47.*vec2(seed,hash(tile+1.)));
	float flash = pow(max(0., sin(t*1.5+seed*47.)),12.);
	float shape = min(d.x + d.y*.18, d.y + d.x*.16);
	return flash*(1.-smoothstep(.25,1.8,shape));
}

// Short paired strokes, shaped like the ripples on the river tiles.
float wavelet(vec2 p, float t) {
	vec2 cell = floor(p);
	float a = hash(cell);
	float b = hash(cell+19.);
	vec2 q = fract(p)-.5;
	q.x += (a-.5)*.38 + .03*sin(t*.6+37.*b);
	q.y += (b-.5)*.47 + .054*sin(t+24.*a);
	float x = q.x/(.14+.13*b);
	float taper = max(0.,1.-x*x);
	float y = q.y+.085*x*x+.017*sin(5.*x+13.*a);
	float crest = 1.-smoothstep(0.,.058*taper+.008,abs(y));
	float echo = 1.-smoothstep(0.,.045*taper+.007,abs(y-.104));
	float shine = .43+.37*sin(t*1.2+41.*b);
	return (crest+.55*echo*smoothstep(.35,.85,taper))*shine*smoothstep(.0,.42,taper);
}

void fragment() {
	float t = TIME;
	float shore = texture(coast,world/2816.+.5).r*170.;
	vec2 p = world*vec2(.012,.019);
	float drift = swell(.30*p+vec2(.012,-.022)*t);
	float roll = swell(p+vec2(.055,.081)*t);
	float small = swell(p*vec2(2.4,3.7)+vec2(drift,roll)-vec2(.055,.14)*t);
	float paint = .5*roll+.35*drift+.15*small;
	float d = shore*(.74+.54*drift)+(roll-.5)*14.+(small-.5)*5.;
	// Broad pigment bands show the shelf and the deeper water offshore.
	vec3 deep = mix(vec3(.044,.156,.31),vec3(.075,.307,.515),drift);
	vec3 water = mix(vec3(.046,.415,.64),deep,smoothstep(63.,155.,d));
	water = mix(vec3(.018,.593,.717),water,smoothstep(32.,77.,d));
	water = mix(vec3(.124,.72,.717),water,smoothstep(14.,35.,d));
	water = mix(vec3(.494,.854,.738),water,smoothstep(3.,15.,d));
	water += vec3(.045,.093,.113)*(paint-.5);
	water += vec3(.023,.059,.074)*(smoothstep(.53,.58,paint)-.5);
	water += vec3(.024,.047,.068)*(smoothstep(.38,.41,paint)-.5);
	float swell_line = shore+4.*(small-.5)+3.*sin(t*1.13+roll*4.);
	float lip = 1.-smoothstep(2.,4.,swell_line);
	float breaker = (1.-smoothstep(.6,2.6,abs(swell_line-9.)))*smoothstep(.27,.62,small);
	float outer = (1.-smoothstep(.25,2.,abs(d-25.+sin(t+roll)*3.)))*smoothstep(.42,.69,roll);
	float foam = clamp(.88*lip+.82*breaker+.53*outer,0.,1.);
	water = mix(water,vec3(.94,1.,.882),foam);
	vec2 surface = world+vec2(roll*5.,drift*4.);
	float strokes = wavelet(surface/vec2(114.,65.),t);
	strokes += .55*wavelet(surface/vec2(69.,43.)+7.27,t*.8);
	water = mix(water,vec3(.665,.941,1.),strokes*smoothstep(8.,44.,shore)*.74);
	water += vec3(.68,.75,.7)*glint(surface,t);
	COLOR = vec4(water,1.);
}
