// Scanned materials. <name>_c is colour; <name>_d packs normal x, normal y, roughness, occlusion. Baked by tools/bake_scans.gd
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; // layered noise, tools/bake_noise.gd
float tn(vec2 p){ return texture(noise_tex,p/64.0,-0.7).r; }
// Tilt a view-space normal by a scan, using screen derivatives for the tangent frame, so any unwrapped mesh works.
vec3 tilt(vec3 pos, vec3 n, vec2 uv, vec2 xy, float k){
	vec3 a=dFdx(pos), b=dFdy(pos); vec2 ua=dFdx(uv), ub=dFdy(uv); vec3 bp=cross(b,n), ap=cross(n,a); float s=sign(dot(a,bp));
	vec3 T=(bp*ua.x+ap*ub.x)*s, B=(bp*ua.y+ap*ub.y)*s; float m=max(dot(T,T),dot(B,B)); if(m<1e-20) return n; float inv=inversesqrt(m);
	vec2 q=xy*k; return normalize(T*inv*q.x-B*inv*q.y+n*sqrt(max(0.05,1.0-dot(xy,xy)))); }
