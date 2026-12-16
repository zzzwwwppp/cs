shader_type canvas_item;
uniform vec2 screen=vec2(1280.,720.);
uniform float opacity = 0.0;
void fragment(){
	vec2 p=(UV-0.5)*screen/264.;
	float d=length(p);
	float shade=smoothstep(.54,1.,d);
	float shine=pow(max(0.,dot(normalize(p+0.0001),vec2(-.67,-.742))),13.)*smoothstep(.53,.95,d);
	vec4 lens=vec4(.03,.12,.16,.025+shade*shade*.55);
	lens.rgb+=vec3(.38,.65,.77)*shine;
	if(d>.978) lens=vec4(.085,.15,.195,1.);
	if(d>1.) lens=vec4(.008,.016,.026,1.);
	COLOR=vec4(lens.rgb,lens.a*opacity);
}
