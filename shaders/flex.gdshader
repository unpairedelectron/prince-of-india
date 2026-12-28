shader_type spatial;
// Wood that gives: a spear's shaft that whips and buckles, the limbs of a bow
// that come back with the string, and hair that swings after them.
render_mode cull_disabled;

uniform vec3 albedo : source_color = vec3(0.4, 0.26, 0.15);
uniform float metal = 0.0;
uniform float rough = 0.6;
uniform vec2 whip = vec2(0.0);        // how far the point is off its line, in metres
uniform vec2 tail_whip = vec2(0.0);   // and the butt
uniform float buckle = 0.0;           // the middle gives way when the point is held
uniform vec3 swing = vec3(0.0);       // where the loose ends of the tassel are, per metre of hair
uniform float limb = 0.0;             // a bow: 0 at rest, 1 drawn
uniform float bow = 0.0;              // it is a bow

void vertex() {
	vec3 p = VERTEX;
	if (bow > 0.5) {
		float w = p.y * p.y / 0.203;
		p.z += limb * 0.105 * min(w, 1.0 + (w - 1.0) * 0.45);
		p.y *= 1.0 - limb * 0.115 * min(w, 1.0);
	} else {
		float ahead = clamp((-p.z - 0.05) / 1.54, 0.0, 1.0);
		float behind = clamp((p.z - 0.45) / 0.80, 0.0, 1.0);
		p.xy += whip * ahead * ahead + tail_whip * behind * behind;
		p.y += buckle * sin(clamp((-p.z + 0.55) / 2.14, 0.0, 1.0) * 3.14159);
		p += swing * UV2.y * (0.6 + 0.4 * UV2.x);
	}
	VERTEX = p;
}

void fragment() {
	ALBEDO = albedo * (COLOR.rgb);
	METALLIC = metal;
	ROUGHNESS = rough;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
