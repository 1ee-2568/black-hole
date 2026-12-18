// BL Kerr Hamiltonian, separated with Mino time. Past ray; E_infinity=1.
// x=(unit direction on BL coordinate sphere with dragging removed,1/r).
// v=dx/dgamma. lambda and Q refer to the future photon.
struct Orbit {float a; float l; float Q; float K; float C; float uh;};
Orbit orbit(float a,float l,float Q){
 return Orbit(a,l,Q,Q+(l-a)*(l-a),a*a-l*l-Q,1./(1.+sqrt(1.-a*a)));
}
vec4 accel(vec4 x,vec4 v,Orbit o){
 float u=x.w,aa=o.a*o.a;
 return vec4(aa*x.z*vec3(0,0,1)-(dot(v.xyz,v.xyz)+aa*x.z*x.z)*x.xyz,
             u*(o.C+u*(3.*o.K-2.*aa*o.Q*u)));
}
void rk(inout vec4 x,inout vec4 v,Orbit o,float h){
 vec4 a=accel(x,v,o),vb=v+(.5*h)*a;
 vec4 b=accel(x+(.5*h)*v,vb,o),vc=v+(.5*h)*b;
 vec4 c=accel(x+(.5*h)*vb,vc,o),vd=v+h*c;
 vec4 d=accel(x+h*vc,vd,o);
 x+=h/6.*(v+2.*(vb+vc)+vd);
 v+=h/6.*(a+2.*(b+c)+d);
}
float constraint(vec4 x,vec4 v,Orbit o){
 float u=x.w,uu=u*u,aa=o.a*o.a;
 float D=1.-2.*u+aa*uu,P=1.+(aa-o.a*o.l)*uu;
 float k=dot(v.xyz,v.xyz)-2.*o.a*o.l+aa*(1.-x.z*x.z);
 return .5*((v.w*v.w-P*P)/D+uu*k)/(1.+aa*uu*x.z*x.z);
}
vec2 rates(vec4 x,Orbit o){
 float u=max(1.e-7,x.w),uu=u*u,aa=o.a*o.a;
 float D=1.-2.*u+aa*uu,P=1.+(aa-o.a*o.l)*uu;
 return vec2((1./uu+aa)*(P/D)+o.a*o.l-aa*(1.-x.z*x.z),o.a*(1.-P/D));
}
vec4 herm(vec4 x,vec4 v,vec4 y,vec4 w,float h,float f){
 return mix(x,y,f*f*(3.-2.*f))+h*f*(1.-f)*mix(v,-w,f);
}
vec4 hermV(vec4 x,vec4 v,vec4 y,vec4 w,float h,float f){
 return 6.*f*(1.-f)*(y-x)/h+v*(1.-f)*(1.-3.*f)+w*f*(3.*f-2.);
}
float stepSize(vec4 x,vec4 v,Orbit o,float base){
 float m=max(abs(v.w),.04);
 float h=min(base,.148*max(.0001,x.w)/m);
 if(v.w<0.&&x.w<1./discData.w)h=base;
 if(v.w>0.)h=min(h,.16*max(.001,o.uh-x.w)/m);
 if(x.z*v.z<0.)h=min(h,max(.22*base,.62*abs(x.z/v.z)));
 return h*control.x;
}
#ifndef DIAG
vec3 blackbody(float T){
 float u=clamp(log(max(T,300.)/300.)/log(2000000./300.),0.,1.);
 return textureLod(spec,vec2((u*4095.+.5)/4096.,.5),0.).rgb;
}
float hashCell(ivec3 i){
 uint n=uint(i.x)*1597334677u+uint(i.y)*3812015801u+uint(i.z)*2798796415u;
 n=(n^(n>>16))*0x7feb352du;n=(n^(n>>15))*0x846ca68bu;
 return float(n^(n>>16))*2.3283064e-10;
}
vec3 sky(vec3 n,float ratio){
 // Synthetic unresolved blackbody stars, Gaussian angular photosphere profiles.
 vec3 c=vec3(0.);
 for(int i=0;i<3;i++){
  vec3 p=n*(i==0?110.:i==1?265.:565.);
  ivec3 k=ivec3(floor(p));vec3 d=fract(p)-.5;
  float f=hashCell(k);
  if(f>.67){
   float T=2900.+26500.*pow(hashCell(k+9),3.);
   c+=blackbody(T*ratio)*exp(-dot(d,d)*(i==0?1250.:i==1?610.:220.))*pow(f,9.);
  }
 }
 return c;
}
// Spatially local isotropic component, unit variance under random lattice values.
float cellField(vec3 p){
 ivec3 k=ivec3(floor(p));vec3 f=fract(p);f=f*f*(3.-2.*f);
 float s=0.;
 for(int j=0;j<8;j++){
  ivec3 b=ivec3(j&1,(j>>1)&1,j>>2);
  vec3 h=mix(1.-f,f,vec3(b));
  s+=h.x*h.y*h.z*(hashCell(k+b)-.5);
 }
 vec3 fac=f*f+(1.-f)*(1.-f);
 return s*inversesqrt(fac.x*fac.y*fac.z/12.);
}
// Lognormal heating; modes at m=3..90 with independent phases.
float pattern(float lr,float phi,float seed){
 float z=0.,norm=0.;
 for(int k=0;k<36;k++){
  float scale=exp(float(k)*.097);
  float m=floor(3.*scale+.5);
  float radial=scale*(4.+12.*hashCell(ivec3(k,17,25)));
  float phase=6.2831853*hashCell(ivec3(k,71,int(seed)));
  float amp=.21*pow(scale,-1./3.);
  z+=amp*cos(m*phi+radial*lr+phase);
  norm+=.25*amp*amp-.015625*amp*amp*amp*amp;
 }
 vec3 pos=vec3(cos(phi),sin(phi),lr)*14.+seed*64.;
 float localZ=.56*cellField(pos)+.36*cellField(pos*2.14)+.24*cellField(pos*4.11)+.15*cellField(pos*8.23);
 return 1.+.22*tanh(z+localZ);
}
vec3 disc(float r,float phi,float p,float t,Orbit o,float ratio){
 float a=o.a,D=r*r-2.*r+a*a,ut,up,ur,T,modulation;
 float ri=discData.x;
 if(r>=ri){
  float root=sqrt(r),omega=1./(r*root+a);
  ut=(r*root+a)/sqrt(r*r*r-3.*r*r+2.*a*r*root);
  up=omega*ut;ur=0.;
  float f=log(r/ri)/log(discData.w/ri);
  T=textureLod(thermal,vec2((f*8191.+.5)/8192.,.25),0.).x;
  float tau=54.,j=floor(t/tau),age=t-tau*j;
  modulation=mix(pattern(log(r),phi-omega*age,j),
                 pattern(log(r),phi-omega*(age-tau),j+1.),smoothstep(0.,tau,age));
 }else{
  float E=discData.y,L=discData.z,P=E*(r*r+a*a)-a*L;
  ut=((r*r+a*a)*P/D+a*(L-a*E))/(r*r);
  up=(a*P/D+L-a*E)/(r*r);
  ur=-sqrt(max(0.,(1.-E*E)*pow((ri-r)/r,3.)));
  float f=(r-1./o.uh)/(ri-1./o.uh);
  vec3 adv=textureLod(thermal,vec2((f*8191.+.5)/8192.,.75),0.).xyz;
  T=adv.x;
  // Two modes frozen into the timelike flow: Phi=phi-Integral(up/ur dr).
  modulation=1.+.14*cos(3.*(phi-adv.z)-.37*(t-adv.y))
                +.08*cos(7.*(phi-adv.z)-.73*(t-adv.y));
 }
  float g=ratio/(ut-o.l*up-p*r*r/D*ur);
  if(control.z==2.)return vec3(o.l,ratio,g);
  if(control.z==3.)return vec3(ut,up,T*pow(modulation,.25));
  if(control.y>1.5)g=1.;
  else if(control.y>.5){
  float ro=eye.x,so=ro*ro+a*a*eye.y*eye.y,do_=ro*ro-2.*ro+a*a;
  float ao=(ro*ro+a*a)*(ro*ro+a*a)-a*a*do_*(1.-eye.y*eye.y);
  g=sqrt(D/(r*r+a*a+2.*a*a/r))*sqrt(ao/(so*do_));
 }
 return blackbody(T*g*pow(max(.001,modulation),.25));
}
#endif
vec4 integrate(vec4 x,vec4 v,Orbit o,float ratio,float tObs){
 float base=.05/max(1.4,sqrt(o.Q+o.l*o.l+o.a*o.a));
 float err=0.,unprojected=0.,worstU=0.,worstP=0.;
 vec2 clockD=vec2(0.);
 for(int i=0;i<2400;i++){
  float h=stepSize(x,v,o,base);
  vec4 y=x,w=v;
  rk(y,w,o,h);
#ifdef DIAG
  unprojected=max(unprojected,abs(constraint(y,w,o)));
#endif
  // Reimpose Carter's radial first integral away from turning points.
  if(y.w>.38&&(abs(w.w)>.22||y.w>o.uh-.02)){
   float u=y.w,aa=o.a*o.a,D=1.-2.*u+aa*u*u;
   float P=1.+(aa-o.a*o.l)*u*u;
   float R=P*P-u*u*D*o.K;
   if(R>.00001)w.w=sign(w.w)*sqrt(R);
  }
#ifdef DIAG
  float H=abs(constraint(y,w,o));
  if(H>err){worstU=y.w;worstP=w.w;}
  err=max(err,H);
  if(control.w>.5&&(y.w<=0.||y.w>=o.uh-.001))return vec4(worstU,err,worstP,unprojected);
  if(y.w<=0.)return vec4(0.,err,i,unprojected);
  if(y.w>=o.uh-.001)return vec4(1.,err,i,unprojected);
#else
  float f=1.;
  bool plane=x.z*y.z<=0.;
  if(plane){
   f=clamp(x.z/(x.z-y.z),0.,1.);
   for(int j=0;j<2;j++){
    float z=herm(x,v,y,w,h,f).z,dz=hermV(x,v,y,w,h,f).z;
    f=clamp(f-z/(dz*h),0.,1.);
   }
   vec4 hp=herm(x,v,y,w,h,f);
   if(hp.w>1./discData.w&&hp.w<o.uh-.001){
    vec2 tm=clockD+h*f/6.*(rates(x,o)+4.*rates(herm(x,v,y,w,h,.5*f),o)+rates(hp,o));
    float phi=atan(hp.y,hp.x)+tm.y;
    float p=hermV(x,v,y,w,h,f).w;
    vec3 rgb=disc(1./hp.w,phi,p,tObs-tm.x,o,ratio);
    return vec4(rgb,1./hp.w);
   }
  }
  if(y.w>=o.uh-.001)return vec4(0.);
  bool escape=y.w<=0.;
  f=escape?clamp(x.w/(x.w-y.w),0.,1.):1.;
  vec4 endP=escape?herm(x,v,y,w,h,f):y;
  clockD+=h*f/6.*(rates(x,o)+4.*rates(herm(x,v,y,w,h,.5*f),o)+rates(endP,o));
  if(escape){
   float a=clockD.y;vec3 n=endP.xyz;
   n.xy=mat2(cos(a),sin(a),-sin(a),cos(a))*n.xy;
   return vec4(sky(normalize(n),ratio),0.);
  }
#endif
  x=y;v=w;
 }
 return vec4(0.,err,0.,-1.);
}
vec4 cameraRay(vec2 coord,float timeOffset){
 // Local basis (e_phi, -e_theta, e_r). Boost a future unit-frequency photon.
 vec3 observer=eye.xyz+drift.xyz*timeOffset;
 float a=eye.w,r=observer.x,mu=observer.y,s=sqrt(1.-mu*mu);
 coord+=timeOffset*(drift.w*vec2(-coord.y,coord.x)-axisZ.w*coord);
 float S=r*r+a*a*mu*mu,D=r*r-2.*r+a*a,A=(r*r+a*a)*(r*r+a*a)-a*a*D*s*s;
 float lapse=sqrt(S*D/A),omega=2.*a*r/A;
 vec3 beta=velocity.xyz;
 float gamma=inversesqrt(1.-dot(beta,beta));
 vec3 k=normalize(axisZ.xyz-coord.x*axisX.xyz-coord.y*axisY.xyz);
 float bv=dot(k,beta);
 vec3 q=k+gamma*(1.+gamma*bv/(gamma+1.))*beta;
 float L=s*sqrt(A/S)*q.x,E=lapse*gamma*(1.+bv)+omega*L;
 float l=L/E,pt=-sqrt(S)*q.y/E;
 float Q=pt*pt+mu*mu*(l*l/(s*s)-a*a);
 float p=q.z*sqrt(S*D)/(r*r*E);
 float ca=cos(observer.z),sa=sin(observer.z);
 vec3 n=vec3(ca*s,sa*s,mu),et=vec3(mu*ca,mu*sa,-s),ep=vec3(-sa,ca,0.);
 return integrate(vec4(n,1./r),vec4(-pt*et-l/s*ep,p),orbit(a,l,Q),1./E,velocity.w+timeOffset);
}
void main(){
 ivec2 px=ivec2(gl_GlobalInvocationID.xy),dim=imageSize(dest);
 if(any(greaterThanEqual(px,dim)))return;
#ifdef DIAG
 if(control.z>.5){
  // Observer at infinity, Bardeen's (alpha,beta). Search capture boundary.
  float angle=(float(px.x)+.5)*6.283185307/float(dim.x);
  float mu=eye.y,s=sqrt(1.-mu*mu),a=eye.w,lo=0.,hi=10.,err=0.,failed=0.;
  for(int j=0;j<23;j++){
   float b=.5*(hi+lo),al=b*cos(angle),be=b*sin(angle);
   float l=-al*s,Q=be*be+mu*mu*(al*al-a*a);
   vec4 z=integrate(vec4(s,0.,mu,1.e-6),vec4(-be*mu,al,be*s,1.),orbit(a,l,Q),1.,0.);
   err=max(err,z.y);failed+=float(z.w<0.);
   if(z.x>.5)lo=b;else hi=b;
  }
  imageStore(dest,px,vec4(.5*(hi+lo),err,failed,0.));return;
 }
#endif
 vec4 total=vec4(0.);
 for(int k=0;k<SAMPLES;k++){
  vec2 off=fract(vec2(.5)+vec2(.754877666,.569840296)*(float(k)-.5*float(SAMPLES-1)));
  vec2 coord=(vec2(px)+off-.5*vec2(dim))*axisX.w;
  float dt=((float(k)+.5)/float(SAMPLES)-.5)*axisY.w;
  total+=cameraRay(coord,dt);
 }
 imageStore(dest,px,total/float(SAMPLES));
}
