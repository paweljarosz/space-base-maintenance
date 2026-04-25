varying mediump vec3 var_texcoord0;

#ifndef EDITOR
uniform lowp samplerCube cubemap;
#endif

void main()
{
#ifdef EDITOR
	mediump float horizon = clamp(var_texcoord0.y * 0.5 + 0.5, 0.0, 1.0);
	lowp vec3 zenith = vec3(0.09, 0.17, 0.31);
	lowp vec3 horizon_color = vec3(0.84, 0.56, 0.26);
	gl_FragColor = vec4(mix(horizon_color, zenith, horizon), 1.0);
#else
	gl_FragColor = textureCube(cubemap, var_texcoord0);
#endif
}
