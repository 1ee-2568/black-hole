vec3 film(vec3 c){
 // Fixed photographic exposure and a smooth shoulder. sRGB encoding.
 c=max(c,vec3(0.))*exposure;
 float y=dot(c,vec3(.2126729,.7151522,.072175));
 float target=1.-exp(-pow(y,1.35));
 c*=target/max(y,1.e-12);
 // Only compress out-of-gamut chroma, towards the neutral of the same Y.
 float peak=max(c.r,max(c.g,c.b));
 if(peak>1.)c=mix(vec3(target),c,(1.-target)/(peak-target));
 return mix(12.92*c,1.055*pow(c,vec3(1./2.4))-.055,greaterThan(c,vec3(.0031308)));
}
void main(){
 ivec2 p=ivec2(gl_GlobalInvocationID.xy);
 if(any(greaterThanEqual(p,imageSize(dest))))return;
 vec3 c=texelFetch(src,p,0).rgb;
 imageStore(dest,p,vec4(film(c).bgr,1.));
}
