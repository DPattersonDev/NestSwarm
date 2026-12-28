shader_type canvas_item;
uniform float breathe=0.0;
uniform float wind=0.0;
uniform float release=0.0;
uniform float phase=0.0;
uniform float walk=0.0;
float influence(vec2 p,vec2 center,vec2 radius){
	return 1.0-smoothstep(0.45,1.0,length((p-center)/radius));
}
vec2 rot_part(vec2 p,vec2 joint,float a,float w){
	vec2 q=p-joint;
	return (vec2(q.x*cos(a)-q.y*sin(a),q.x*sin(a)+q.y*cos(a))+joint-p)*w;
}
void vertex(){
	vec2 p=VERTEX;
	vec2 d=vec2(0.0);
	float bow=influence(p,vec2(305.0,145.0),vec2(75.0,154.0));
	d+=rot_part(p,vec2(318.0,146.0),-.08*wind+.10*release,bow);
	d+=vec2(4.0*release,-3.0*wind)*bow;
	d+=vec2(-12.0*wind+10.0*release,2.0*wind)*influence(p,vec2(178.0,123.0),vec2(74.0,34.0));
	d+=rot_part(p,vec2(178.0,155.0),.07*breathe-.10*wind+.14*release,influence(p,vec2(98.0,106.0),vec2(110.0,117.0)));
	d+=vec2(-4.0*breathe,2.0*breathe)*influence(p,vec2(96.0,266.0),vec2(103.0,107.0));
	d+=vec2(0.0,-1.8*breathe-4.0*walk*abs(sin(phase)))*influence(p,vec2(212.0,180.0),vec2(65.0,122.0));
	d+=vec2(11.0*sin(phase)*walk,-9.0*max(0.0,sin(phase))*walk)*influence(p,vec2(196.0,355.0),vec2(31.0,75.0));
	d+=vec2(-11.0*sin(phase)*walk,-9.0*max(0.0,-sin(phase))*walk)*influence(p,vec2(224.0,385.0),vec2(34.0,63.0));
	VERTEX=p+d;
}
