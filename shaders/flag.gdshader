shader_type spatial;
// The standards, gold thread on cloth: Mewar's golden sun on crimson, and the
// long pointed flag with a shining sun of Akbar's army (make_flags.py names the
// sources). The wave grows from the pole (UV.x = 0) to the free edge. A flag that
// changes hands furls to its pole and comes out as the other one.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D cloth : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 color : source_color = vec4(0.56, 0.11, 0.07, 1.0);
uniform vec4 gold : source_color = vec4(0.90, 0.64, 0.24, 1.0);
uniform float ours = 1.0;        // 1 = Mewar, 0 = the emperor's; between them it is furled
uniform float plain = 0.0;       // 1 = a temple's flag: cloth without a sign
uniform float phase = 0.0;
uniform vec2 size = vec2(1.9, 1.19);
const float LONG = 1.4;
varying float across;
varying float fold;

void vertex() {
	float k = UV.x;
	float mine = step(0.5, ours);
	float out_ = smoothstep(0.0, 1.0, abs(ours * 2.0 - 1.0));
	float a = TIME * 4.0 + phase - k * 7.0 - UV.y * 1.1;
	float b = TIME * 6.7 + phase * 1.7 - k * 13.0 + UV.y * 3.0;
	float amp = 0.02 + 0.17 * k;
	VERTEX.z += sin(a) * amp + sin(b) * 0.035 * k;
	float dz = (cos(a) * -7.0 * amp + cos(b) * -13.0 * 0.035 * k) / size.x;
	VERTEX.y *= mix(1.0 - 0.94 * k, 1.0, mine);
	across = (0.5 - UV.y) * mix(1.0 - 0.94 * k, 1.0, mine);
	VERTEX.x += k * size.x * ((mix(LONG, 1.0, mine)) * mix(0.10, 1.0, out_) - 1.0);
	VERTEX.y -= k * k * 0.13 * size.y + (1.0 - out_) * k * 0.3;
	NORMAL = normalize(vec3(-dz, 0.12, 1.0));
	fold = dz;
}

void fragment() {
	float mine = step(0.5, ours);
	vec2 at = vec2(clamp(UV.x, 0.002, 0.998), 0.5 - across);
	vec3 t = texture(cloth, vec2((at.x + 1.0 - mine) * 0.5, at.y)).rgb;
	t.rb *= 1.0 - plain;
	vec3 c = mix(color.rgb, gold.rgb, t.r);
	c = mix(c, vec3(0.16, 0.05, 0.03), t.b * 0.8 * t.r);
	c *= 0.42 + 1.16 * t.g;
	c *= 1.0 - 0.30 * smoothstep(0.1, 0.9, abs(fold)) + 0.16 * smoothstep(0.0, 0.7, fold);
	ALBEDO = c;
	BACKLIGHT = c * 0.35;
	ROUGHNESS = 0.9;
}
