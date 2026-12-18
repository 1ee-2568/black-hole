const float PI=3.14159265;
const float bc=2.59807621;
float sat(float x){return clamp(x,0.,1.);}
uint mixbits(uint x){
 x^=x>>16;x*=0x7feb352du;x^=x>>15;x*=0x846ca68bu;return x^(x>>16);
}
float hash3(ivec3 p){
 return float(mixbits(uint(p.x)*179424673u+uint(p.y)*9887u+uint(p.z)*92837111u))*2.3283064e-10;
}
float noise3(vec3 p){
 ivec3 i=ivec3(floor(p));vec3 f=fract(p); f=f*f*(3.-2.*f);
 vec4 a=vec4(hash3(i),hash3(i+ivec3(1,0,0)),hash3(i+ivec3(0,1,0)),hash3(i+ivec3(1,1,0)));
 i.z++;
 vec4 b=vec4(hash3(i),hash3(i+ivec3(1,0,0)),hash3(i+ivec3(0,1,0)),hash3(i+ivec3(1,1,0)));
 vec4 c=mix(a,b,f.z);vec2 d=mix(c.xz,c.yw,f.x);return mix(d.x,d.y,f.y);
}
float cloud(vec3 p){
 float n=0.,amp=.51;
 for(int j=0;j<7;j++){n+=amp*noise3(p);p=p*2.09+17.;amp*=.54;}return n;
}
vec3 sky(vec3 d){
 float lat=dot(d,normalize(vec3(-.51,.06,1.)))+.11;
 float a=cloud(d*6.),b=cloud(d*27.+a*4.);
 float dust=exp(-abs(lat+.34*(a-.5)+.12*(b-.5))*12.);
 vec3 c=vec3(.001,.0017,.003)+pow(a,3.)*vec3(.017,.033,.062);
 c+=dust*pow(b,5.)*mix(vec3(.09,.21,.43),vec3(.42,.27,.18),a);
 for(int k=0;k<3;k++){
  vec3 p=d*(k==0?58.:k==1?152.:347.);
  ivec3 cell=ivec3(floor(p));float h=hash3(cell);
  vec3 v=fract(p)-.5;
  float l=dot(v,v);
  float s=exp(-l*(k==0?405.:k==1?152.:70.));
  c+=mix(vec3(.48,.72,1.),vec3(1.,.77,.5),hash3(cell+19))*s*pow(h,5.)*(k==0?7.:k==1?2.1:.85)*(.55+dust);
 }
 return c*params.w;
}
float eddies(float x,float phi,float t,float w){
 float q=phi-w*t+5.*x;
 vec3 p=vec3(cos(q)*11.,sin(q)*11.,x*39.);
 float warp=noise3(p*.43);
 p.z+=2.4*warp+.76*noise3(p*1.34);
 return cloud(p);
}
vec4 gas(float r,vec3 pos,float L,float t){
 float x=log(r/3.);
 float w=params.y*pow(3./max(r,1.4),1.5);
 float phi=atan(pos.y,pos.x);
 float epoch=floor(t/3.);
 float f=fract(t/3.);
 float n=mix(eddies(x,phi-epoch*2.4,f*3.,w),eddies(x,phi-(epoch+1.)*2.4,(f-1.)*3.,w),smoothstep(0.,1.,f));
 float stripes=noise3(vec3(91.*x+1.8*n,7.,3.))+.55*noise3(vec3(226.*x+n,6.,1.));
 float rho=exp((n-.55)*6.5+(stripes-.78)*1.45);
 float plunge=1.-smoothstep(2.85,4.05,r);
 float arm=.5+.5*cos(5.*phi+26.*x+3.*t+2.*n+.85*sin(3.*phi+5.*x-1.3*t));
 rho*=mix(1.,(.008+3.6*pow(arm,6.))*smoothstep(1.14,3.2,r),plunge);
 float g=sqrt(max(.005,1.-1.45/r))/max(.4,1.+.64*L*inversesqrt(2.*r*r*r));
 float heat=pow(3.4/r,1.55)*pow(g,1.7)*smoothstep(1.1,3.2,r);
 vec3 col=mix(vec3(1.,.105,.029),vec3(1.,.48,.145),smoothstep(.04,.38,heat));
 col=mix(col,vec3(1.,.90,.73),smoothstep(.35,1.,heat));
 float edge=1.-smoothstep(10.,18.,r);
 col=mix(col,vec3(1.,.094,.017),plunge*.91);
 float power=3.25*heat*pow(3./r,1.36)*rho*edge*params.x;
 return vec4(col*power,1.-exp(-rho*edge*2.8));
}
// Schwarzschild orbit in its conserved plane, u=Rs/r, v=du/dphi
vec2 slope(vec2 y){return vec2(y.y,1.5*y.x*y.x-y.x);}
vec2 advanceRay(vec2 y,float h){
 vec2 a=slope(y),b=slope(y+.5*h*a),c=slope(y+.5*h*b),d=slope(y+h*c);
 return y+h/6.*(a+2.*(b+c)+d);
}
vec3 traceRay(vec2 coord,float shutter){
 float t=forwardV.w+shutter/24.;
 vec3 obs=origin.xyz+shutter*dEye.xyz;
 vec3 eye=normalize(obs);
 vec3 dir=normalize(forwardV.xyz+shutter*dForward.xyz+coord.x*(rightV.xyz+shutter*dRight.xyz)+coord.y*(upV.xyz+shutter*dUp.xyz));
 vec3 axis=cross(eye,dir);
 float sn=max(1.e-7,length(axis));
 vec3 tangent=cross(axis/sn,eye);
 float u0=1./length(obs);
 float impact=sn/(u0*sqrt(1.-u0));
 float hit=atan(-eye.z,tangent.z);
 if(hit<0.)hit+=PI;
 vec2 y=vec2(u0,-dot(dir,eye)/impact);
 float ang=0.,trans=1.;
 vec3 rgb=vec3(0.);
 for(int j=0;j<168;j++){
  float stepA=min(.092,hit-ang);
  vec2 nextY=advanceRay(y,stepA);
  if(nextY.x<=0.){
   float escape=ang+atan(y.x,-y.y);
   rgb+=trans*sky(eye*cos(escape)+tangent*sin(escape));break;
  }
  y=nextY;ang+=stepA;
  if(y.x>=1.)break;
  if(ang>=hit-.00001){
   if(y.x>1./18.){
    vec4 m=gas(1./y.x,eye*cos(hit)+tangent*sin(hit),impact*axis.z/sn,t);
    rgb+=trans*m.rgb;trans*=1.-m.a;
    if(trans<.003)break;
   }
   hit+=PI;
  }
 }
 float z=(impact-bc)/max(.003,origin.w*.65);
 rgb+=params.z*vec3(1.,.7,.37)*exp(-z*z)*(.2+trans);
 return vec3(rgb);
}
void main(){
 ivec2 p=ivec2(gl_GlobalInvocationID.xy);
 if(any(greaterThanEqual(p,imageSize(dest))))return;
 vec3 c=vec3(0.);
 for(int k=0;k<SAMPLES;k++){
  vec2 jitter=fract(vec2(.5)+vec2(.754877666,.569840296)*(float(k)-float(SAMPLES-1)*.5));
  vec2 uv=(vec2(p)+jitter-.5*vec2(imageSize(dest)))*rightV.w;
  float shutter=.52*((float(k)+.5)/float(SAMPLES)-.5);
  c+=traceRay(uv,shutter);
 }
 vec2 uv=(vec2(p)+.5-.5*vec2(imageSize(dest)))*rightV.w;
 vec3 view=normalize(forwardV.xyz+uv.x*rightV.xyz+uv.y*upV.xyz);
 float b=length(cross(origin.xyz,view))/sqrt(1.-1./length(origin.xyz));
 imageStore(dest,p,vec4(c/float(SAMPLES),smoothstep(2.14,2.69,b)));
}
