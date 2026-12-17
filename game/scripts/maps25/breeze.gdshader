shader_type spatial;
render_mode cull_disabled;
void vertex(){
	if (COLOR.a>.5) {
		VERTEX.z+=UV.x*.167*sin(7.*UV.x+TIME*3.2+VERTEX.x);
		VERTEX.y+=UV.x*.082*cos(9.*UV.x-TIME*4.);
	} else {
		float weight=sin(3.14159*UV.x);
		VERTEX.x+=.085*weight*sin(TIME*1.2+VERTEX.z*.11);
		VERTEX.z+=.105*weight*cos(TIME*1.46+VERTEX.x*.11);
	}
}
void fragment(){
	ALBEDO=COLOR.rgb;
	if(COLOR.a>.5 && abs(UV.y-.44+abs(UV.x-.41)*.6)<.105) ALBEDO=vec3(.92,.92,.8);
	ROUGHNESS=.67;
}
