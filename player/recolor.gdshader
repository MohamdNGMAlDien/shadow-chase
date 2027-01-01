shader_type spatial;
// يلوّن ثياب الشخصية ويترك البشرة على حالها

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec3 wash : source_color = vec3(1.0);

void fragment() {
	vec3 base = texture(albedo_texture, UV).rgb;
	// البشرة: أحمرها أكبر من أخضرها من أزرقها، وهي فاتحة
	bool skin = base.r > 0.45 && base.r > base.g * 1.15 && base.g > base.b * 1.05 && base.g > base.r * 0.4;
	float light = dot(base, vec3(0.299, 0.587, 0.114));
	ALBEDO = skin ? base : mix(base, wash * (0.2 + light * 1.5), 0.85);
	ROUGHNESS = 0.9;
}
