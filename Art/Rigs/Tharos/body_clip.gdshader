shader_type canvas_item;
// Restrict the leftover atlas body to central torso/hair. Independent
// limb/wing layers must not reveal duplicate idle hooks, feet or outlines.
const vec2 KEEP[17] = vec2[17](
	vec2(105.0,65.0),
	vec2(145.0,61.0),
	vec2(171.0,79.0),
	vec2(197.0,101.0),
	vec2(218.0,135.0),
	vec2(224.0,170.0),
	vec2(212.0,199.0),
	vec2(190.0,223.0),
	vec2(167.0,228.0),
	vec2(158.0,206.0),
	vec2(135.0,223.0),
	vec2(104.0,213.0),
	vec2(109.0,182.0),
	vec2(98.0,165.0),
	vec2(96.0,137.0),
	vec2(104.0,109.0),
	vec2(89.0,82.0)
);
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	bool inside = false;
	for (int i=0; i<17; i++) {
		vec2 a=KEEP[i];
		vec2 b=KEEP[(i+1)%17];
		if ((a.y>p.y)!=(b.y>p.y)) {
			if (p.x<(b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x) inside=!inside;
		}
	}
	COLOR.a *= inside ? 1.0 : 0.0;
}
