shader_type spatial;
render_mode cull_disabled;
varying vec2 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
 VERTEX.y+=sin(TIME*1.5+p.x*.67+p.y)*.072;
}
float wave(vec2 a){
 return sin(a.x*2.6+a.y+TIME*1.8)*.3+cos(a.x-a.y*3.83+TIME*1.56)*.17+sin(a.x*14.+a.y*6.3+TIME*3.5)*.042;
}
void fragment(){
 float f=wave(p);
 vec2 n=vec2(f-wave(p+vec2(.07,0.)),f-wave(p+vec2(0.,.07)));
 NORMAL_MAP=vec3(n*.8+.5,.95);
 ALBEDO=mix(vec3(.017,.19,.23),vec3(.11,.41,.49),smoothstep(.21,.6,f));
 METALLIC=.55;
 ROUGHNESS=.131;
}
