shader_type sky;
// A lid of snow cloud: torn layers, brighter where the sun is trying to come through.
#include "noise.gdshaderinc"
uniform vec3 top : source_color = vec3(0.02,0.03,0.07);
uniform vec3 low : source_color = vec3(0.2,0.25,0.35);
void sky(){ float y=clamp(EYEDIR.y,0.0,1.0); vec3 c=mix(low,top,pow(y,0.42)); vec2 p=EYEDIR.xz/(EYEDIR.y+0.22); float a=fbm(p*1.1+TIME*0.008), b=fbm(p*2.9+a*1.6-TIME*0.013), d=fbm(p*0.5-3.0+TIME*0.004);
	float m=smoothstep(0.32,0.72,a*0.6+b*0.4); vec3 cl=mix(top*0.72,low*1.12,smoothstep(0.3,0.75,b*0.55+d*0.5)); c=mix(c,cl,m*0.8*smoothstep(0.0,0.22,y)); float s=max(dot(EYEDIR,LIGHT0_DIRECTION),0.0); c+=LIGHT0_COLOR*LIGHT0_ENERGY*(pow(s,6.0)*0.035+pow(s,60.0)*0.10)*(1.0-m*0.6); COLOR=c; }
