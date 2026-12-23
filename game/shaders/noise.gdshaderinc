float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
vec2 h22(vec2 p){ float n=h21(p); return vec2(n,h21(p+n+17.1)); }
float ih(ivec2 i){ uvec2 u=uvec2(i+ivec2(4096))*uvec2(1597334673u,3812015801u); uint n=(u.x^u.y)*1597334673u; n^=n>>15u; return float(n&0xffffffu)/16777215.0; } // whole-number hash: no seams
float vn(vec2 p){ ivec2 i=ivec2(floor(p)); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(ih(i),ih(i+ivec2(1,0)),f.x),mix(ih(i+ivec2(0,1)),ih(i+ivec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=0.5,s=0.0; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+vec2(17.0,9.2); a*=0.5; } return s; }
// Large, slow undulation of the quarry floor. scripts/main.gd has the same function.
float ground_base(vec2 p){ return 0.35*sin(p.x*0.09+1.3)*cos(p.y*0.075)+0.18*sin(p.x*0.21-p.y*0.17); }
// Bump a normal from a height value with screen derivatives: no tangents needed.
vec3 bump(vec3 pos, vec3 n, float h, float amount){
	vec3 dx=dFdx(pos), dy=dFdy(pos); float hx=dFdx(h), hy=dFdy(h);
	vec3 r1=cross(dy,n), r2=cross(n,dx); float det=dot(dx,r1);
	vec3 g=sign(det)*(hx*r1+hy*r2);
	return normalize(abs(det)*n-amount*g);
}
