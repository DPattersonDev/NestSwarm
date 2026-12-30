shader_type canvas_item;
// Restrict the leftover atlas body to central torso/hair. Independent
// limb/wing layers must not reveal duplicate idle hooks, feet or outlines.
const vec2 KEEP[26] = vec2[26](
	vec2(120.0,72.0),
	vec2(185.0,74.0),
	vec2(205.0,65.0),
	vec2(220.0,80.0),
	vec2(240.0,85.0),
	vec2(265.0,103.0),
	vec2(293.0,125.0),
	vec2(295.0,145.0),
	vec2(283.0,160.0),
	vec2(281.0,208.0),
	vec2(267.0,219.0),
	vec2(259.0,250.0),
	vec2(264.0,290.0),
	vec2(251.0,305.0),
	vec2(242.0,353.0),
	vec2(208.0,345.0),
	vec2(205.0,298.0),
	vec2(181.0,272.0),
	vec2(178.0,218.0),
	vec2(130.0,228.0),
	vec2(80.0,241.0),
	vec2(48.0,222.0),
	vec2(52.0,185.0),
	vec2(81.0,145.0),
	vec2(110.0,124.0),
	vec2(150.0,101.0)
);
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	bool inside = false;
	for (int i=0; i<26; i++) {
		vec2 a=KEEP[i];
		vec2 b=KEEP[(i+1)%26];
		if ((a.y>p.y)!=(b.y>p.y)) {
			if (p.x<(b.x-a.x)*(p.y-a.y)/(b.y-a.y)+a.x) inside=!inside;
		}
	}
	COLOR.a *= inside ? 1.0 : 0.0;
}
