#version 140

in mediump vec2 var_texcoord0;
in mediump vec4 var_color;

uniform fs_uniforms
{
	mediump vec4 tint;
};

uniform mediump sampler2D texture_sampler;

out vec4 out_fragColor;

void main()
{
	vec4 texel = texture(texture_sampler, var_texcoord0.xy);
	float mask = max(max(texel.r, texel.g), max(texel.b, texel.a));
	float alpha = mask * var_color.a * tint.a;
	vec3 color = tint.rgb * (0.55 + (mask * 2.45));
	out_fragColor = vec4(color * alpha * 1.8, alpha);
}
