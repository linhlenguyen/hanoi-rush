// The browser renderer (Compatibility) lights in display colours, the desktop one in linear light.
vec3 lin(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return pow(c, vec3(2.2));
#endif
}

// A colour already worked out in linear light.
vec3 shown(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(c, vec3(0.4545));
#else
	return c;
#endif
}
