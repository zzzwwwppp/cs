shader_type canvas_item;
render_mode unshaded;
uniform sampler2D stage : hint_screen_texture, filter_linear_mipmap;
uniform int mode;
uniform float blur;
void fragment(){
	vec2 p=SCREEN_UV;
	vec3 scene=textureLod(stage,p,blur).rgb;
	vec3 ink=vec3(.044,.067,.091);
	if(mode==0){
		float f=smoothstep(.21,.72,p.x);
		scene=mix(ink,scene*vec3(.83,.89,.95),.047+.85*f);
		scene=mix(scene,ink,.98*pow(abs(2.*p.y-1.),4.)+.15);
		vec2 grid=p*vec2(31.,18.)+vec2(TIME*.12,TIME*.22);
		vec2 id=floor(grid);
		float mote=fract(sin(dot(id,vec2(43.8,59.7)))*231.11);
		scene+=smoothstep(.94,1.,mote)*(1.-smoothstep(.0,.048,length(fract(grid)-.5)))*vec3(.65,.52,.33);
		scene+=vec3(.13,.08,.038)*smoothstep(.5,.9,p.x)*(1.-p.y);
	}else if(mode==2){
		scene=mix(ink,scene,.38);
	}else{
		scene=mix(ink,scene,.058+.13*p.x*(1.-p.y));
	}
	COLOR=vec4(scene,1.);
}
