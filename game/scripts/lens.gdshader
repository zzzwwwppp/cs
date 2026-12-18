shader_type canvas_item;
uniform vec2 screen=vec2(1280.,720.);
uniform float opacity = 0.0;
void fragment(){
	vec2 p=(UV-0.5)*screen/264.;
	float d=length(p);
	float shade=smoothstep(.54,1.,d);
	float shine=pow(max(0.,dot(normalize(p+0.0001),vec2(-.67,-.742))),13.)*smoothstep(.53,.95,d);
	vec4 lens=vec4(.11,.107,.082,.015+shade*shade*.75);
	lens.rgb+=vec3(.28,.34,.31)*shine;
	if(d>.978) lens=vec4(vec3(.046+.02*cos(510.*d)),1.);
	if(d>1.) lens=vec4(0.,0.,0.,1.);
	COLOR=vec4(lens.rgb,lens.a*opacity);
}
