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
vec3 sky(vec3 d,float compression){
 float lat=dot(d,normalize(vec3(-.64,.073,1.)))+.105;
 float a=cloud(d*13.),b=cloud(d*48.+a*3.),detail=cloud(d*180.+b*2.);
 float dust=exp(-abs(lat+.10*(a-.5)+.064*(b-.5))*23.);
 vec3 c=vec3(.00025,.00045,.001);
 c+=dust*pow(b,4.5)*detail*mix(vec3(.065,.29,.86),vec3(.94,.23,.095),smoothstep(.38,.72,a));
 c+=pow(a,6.)*vec3(.012,.03,.083);
 for(int k=0;k<4;k++){
  vec3 p=d*(k==0?82.:k==1?208.:k==2?490.:1000.);
  ivec3 cell=ivec3(floor(p));float h=hash3(cell);
  vec3 v=fract(p)-.5;
  float l=dot(v,v);
  float s=exp(-l*(k==0?590.:k==1?255.:k==2?132.:75.));
  c+=mix(vec3(.32,.62,1.),vec3(1.,.68,.37),hash3(cell+19))*s*pow(h,6.)*(k==0?14.:k==1?3.6:k==2?1.1:.33)*(.54+dust*3.);
 }
 return c*params.w*mix(.075,1.,smoothstep(.05,.52,compression))*2.1;
}
float eddies(float x,float phi,float t,float w){
 float q=phi-w*t+3.8*x;
 vec3 p=vec3(cos(q)*6.,sin(q)*6.,x*24.);
 float warp=noise3(p*.38);
 p.z+=3.2*warp+.8*noise3(p*1.65);
 p.xy+=vec2(.9,-1.2)*noise3(p*.85);
 return .55*cloud(p)+.28*cloud(p*.34+8.)+.17*cloud(p*vec3(1.4,1.4,4.5));
}
// Evaluate the moving head and trailing arc of each infalling packet.
float streams(float r,float phi,float t,float n){
 float value=0.;
 for(int i=0;i<14;i++){
  float j=floor(t*1.32)+float(i)-13.;
  float age=(t*1.32-j)*.1;
  float seed=hash3(ivec3(int(j)-77,95,17));
  float q=mod(phi-2.4*j-1.2*seed+.25,2.*PI)-.25;
  float path=(sqrt(max(.001,1.44+16.*q))-1.2)/8.;
  float lag=age-path;
  float center=4.27-3.29*path*path+.062*sin(q*8.+j)+.23*(n-.5);
  float y=(r-center)/(.053+.092*seed);
  float tail=exp(-max(0.,lag)*5.-max(0.,-lag)*110.);
  float head=exp(-pow(abs(lag)*38.,2.));
  value+=smoothstep(0.,.16,age)*(1.-smoothstep(.91,1.32,age))*smoothstep(0.,.15,q)
         *(exp(-y*y)+.35*exp(-3.*abs(y-1.85)))*(2.4*tail+6.*head)*(.35+seed);
 }
 return .105*value;
}
// Projected coronal ejecta: independent of the equatorial transfer function.
vec3 corona(float b,float phi,float t){
 if(b<1.28||b>4.25)return vec3(0.);
 vec3 c=vec3(0.);
 for(int i=0;i<5;i++){
  float id=floor(t*.84)-float(i);
  float age=(t*.84-id)/3.1;
  float seed=hash3(ivec3(int(id)+829,13,43));
  float q=mod(phi-2.4*id-1.47*seed-1.21+.12,2.*PI)-.12;
  float s=(sqrt(max(.01,2.25+11.2*q))-1.5)/5.6;
  float lag=age-s;
  float wav=noise3(vec3(4.*q,id,age*2.));
  float r=3.78-2.37*s*s+.085*(wav-.5)+.08*sin(4.*q+id);
  float x=(b-r)/(.024+.041*seed+.036*(1.-s));
  float n=noise3(vec3(x*.84,11.*q-9.*age,id+2.));
  x+=.76*(n-.5);
  float fil=exp(-x*x)+.39*exp(-abs(3.*(x-1.72)))+.22*exp(-abs(4.*(x+1.89)));
  float head=exp(-pow(38.*abs(lag),2.));
  float tail=exp(-max(lag,0.)*5.8-max(-lag,0.)*126.);
  float envelope=smoothstep(.03,.33,q)*(1.-smoothstep(.78,1.02,s))*(1.-smoothstep(.95,1.32,age));
  vec3 col=mix(vec3(1.,.014,.001),vec3(1.,.55,.088),smoothstep(1.83,3.65,b));
  c+=col*envelope*fil*(tail*1.65+head*6.3)*(.18+n*1.89)*(.64+seed);
 }
 return c;
}
vec4 gas(float r,vec3 pos,float L,float t){
 float x=log(r/3.);
 float w=params.y*pow(3./max(r,1.4),1.5);
 float phi=atan(pos.y,pos.x);
 float epoch=floor(t/3.);
 float f=fract(t/3.);
 float n=mix(eddies(x,phi-epoch*2.4,f*3.,w),eddies(x,phi-(epoch+1.)*2.4,(f-1.)*3.,w),smoothstep(0.,1.,f));
 float swirl=phi-.61*t+3.7*x;
 float field=cloud(vec3(cos(swirl)*2.65,sin(swirl)*2.65,7.*x+2.*n));
 float stripes=noise3(vec3(35.*x+5.*n,7.,3.));
 float rho=exp((n-.55)*10.+(field-.55)*5.8+(stripes-.5)*1.1);
 float plunge=1.-smoothstep(3.45,4.65,r+1.32*(n-.55)+1.62*(field-.55));
 float stream=r<4.65?streams(r,phi,t,n):0.;
 rho=rho*(1.-.997*plunge)+stream*(.4+rho*.38);
 float g=sqrt(max(.005,1.-1.45/r))/max(.4,1.+.64*L*inversesqrt(2.*r*r*r));
 float heat=pow(4./r,1.85)*pow(g,1.4)*smoothstep(1.25,3.7,r);
 float hot=heat*(.84+.37*n);
 vec3 col=mix(vec3(1.,.022,.002),vec3(1.,.319,.023),smoothstep(.11,.56,hot));
 col=mix(col,vec3(1.,.89,.71),smoothstep(.48,.92,hot));
 float edge=1.-smoothstep(8.2,12.8,r);
 col=mix(col,vec3(1.,.032,.002),plunge*(1.-smoothstep(2.3,4.2,r)));
 float power=4.3*heat*pow(4./max(3.5,r),1.65)*rho*edge*params.x;
 float tau=2.7*rho+8.*(1.-plunge);
 tau=mix(tau,9.,smoothstep(5.8,8.4,r));
 float opacity=mix(1.-exp(-tau*edge),1.-smoothstep(9.5,12.8,r),smoothstep(7.,8.7,r));
 return vec4(col*power,opacity);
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
 float ang=0.,trans=1.,foreground=1.;
 vec3 rgb=vec3(0.);
 for(int j=0;j<256;j++){
  float stepA=min(.062,hit-ang);
  vec2 nextY=advanceRay(y,stepA);
  if(nextY.x<=0.){
   float escape=ang+atan(y.x,-y.y);
   rgb+=trans*sky(eye*cos(escape)+tangent*sin(escape),abs(sin(escape))/sn);break;
  }
  y=nextY;ang+=stepA;
  if(y.x>=1.)break;
  if(ang>=hit-.00001){
   if(y.x>1./13.){
    vec4 m=gas(1./y.x,eye*cos(hit)+tangent*sin(hit),impact*axis.z/sn,t);
    rgb+=trans*m.rgb;trans*=1.-m.a;
    if(hit<1.55)foreground=trans;
    if(trans<.003)break;
   }
   hit+=PI;
  }
 }
 float z=(impact-bc)/max(.003,origin.w*.65);
 rgb+=params.z*vec3(1.,.7,.37)*exp(-z*z)*(.24*foreground+trans);
 if(foreground>.003)rgb+=foreground*corona(impact,atan(coord.y,coord.x),t);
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
 imageStore(dest,p,vec4(c/float(SAMPLES),smoothstep(1.65,2.85,b)));
}
