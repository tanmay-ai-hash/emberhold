shader_type spatial;
// Matte black blocks: flat broken faces, a dull sheen on the edges, frost only where it could settle
#include "noise.gdshaderinc"
uniform float facet = 0.8; uniform float bed = 0.0; // 1 for the fine slack underneath
varying vec3 wp; varying float id;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; id=h21(vec2(MODEL_MATRIX[3].x*3.1,MODEL_MATRIX[3].z*2.7)); }
void fragment(){
	float d=length(VERTEX); vec3 fn=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if(dot(fn,VERTEX)>0.0) fn=-fn; vec3 n=normalize(mix(NORMAL,fn,mix(facet,0.0,bed))); vec3 W=normalize((INV_VIEW_MATRIX*vec4(n,0.0)).xyz);
	vec3 q=wp*(bed>0.5?9.0:7.0); float g=fbm(q.xz+q.y*0.7), vein=fbm(vec2(q.x*0.6+q.y*2.6,q.z*0.6)); float cell=vn(wp.xz*17.0+wp.y*11.0);
	vec3 c=mix(vec3(0.008,0.009,0.011),vec3(0.034,0.036,0.041),g)*mix(0.7,1.45,id); c=mix(c,vec3(0.085,0.088,0.096),smoothstep(0.62,0.8,vein)*0.5); if(bed>0.5) c*=0.55+0.9*cell;
	float fr=fbm(wp.xz*2.1+wp.y); float s=smoothstep(0.7,0.98,W.y+(fr-0.5)*0.6)*smoothstep(0.56,0.68,fbm(wp.xz*0.42+3.0))*0.8; ALBEDO=mix(c,vec3(0.62,0.67,0.74),s);
	ROUGHNESS=mix(mix(0.62,0.36,smoothstep(0.45,0.7,vein)),0.85,s); SPECULAR=0.45; NORMAL=bump(VERTEX,n,mix(g+0.5*vein,cell*1.6+g,bed),mix(0.03+0.03*(0.8-facet),0.07,bed)*(1.0-smoothstep(12.0,45.0,d)));
}
