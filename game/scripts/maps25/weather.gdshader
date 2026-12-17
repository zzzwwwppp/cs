shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform int zone;
void vertex(){
	vec3 seed=INSTANCE_CUSTOM.xyz;
	float speed=zone==4?13.:zone==2?1.53:.57;
	float height=mod(seed.y*13.-TIME*speed,13.);
	float gust=zone==4?.04:1.3;
	vec2 p=(seed.xz-.5)*vec2(44.,55.)+gust*vec2(sin(TIME+seed.y*23.),cos(TIME*.76+seed.z*24.));
	vec2 a=abs(p);
	bool roof=false;
	if(zone==2)roof=(abs(p.x-sign(p.y)*13.)<5.6 && abs(a.y-10.)<6.7) || (a.x<10. && a.y<2.46);
	if(zone==4)roof=(p.x< -9.5 && a.y<6.3) || (p.x>15.8 && a.y<10.) || (a.x<10. && a.y<2.6);
	if(zone==1)roof=a.x>14.;
	if(roof && height<7.1)height=-12.;
	VERTEX+=vec3(p.x,height,p.y);
}
void fragment(){
	ALBEDO=zone==2?vec3(.94,.96,.99):zone==4?vec3(.71,.8,.98):vec3(.95,.74,.47);
	ALPHA=zone==2?.82:.29;
}
