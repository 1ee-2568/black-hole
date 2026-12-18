void main(){
 ivec2 p=ivec2(gl_GlobalInvocationID.xy);
 if(any(greaterThanEqual(p,imageSize(dest))))return;
 vec2 uv=(vec2(p)+.5)/vec2(imageSize(dest));
#ifdef SMALL
 vec2 px=.55/vec2(textureSize(src,0));
 vec3 c=vec3(0.);
 for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)
 c+=texture(src,uv+px*vec2(x,y)*1.55).rgb*float((2-abs(x))*(2-abs(y)))/16.;
 imageStore(dest,p,vec4(c,1.));
#else
 vec4 base=texture(src,uv);
 vec3 c=base.rgb;
 vec3 nearGlow=texture(s1,uv).rgb*.032+texture(s2,uv).rgb*.035+texture(s3,uv).rgb*.039;
 vec3 farGlow=texture(s4,uv).rgb*.052+texture(s5,uv).rgb*.050+texture(s6,uv).rgb*.047;
 farGlow+=smoothstep(.0,1.,2.-grade.w)*(.042*texture(s7,uv).rgb+.031*texture(s8,uv).rgb);
 vec3 flare=vec3(0.);
 for(int j=-72;j<=72;j++)flare+=texture(s3,uv+vec2(float(j)*.003,0.)).rgb*.00066*(1.-smoothstep(.0,72.,abs(float(j))));
 vec3 halo=nearGlow+(farGlow*1.63+flare*2.3)*vec3(1.,.56,.23);
 c+=grade.x*halo*max(base.a,smoothstep(.003,.23,c.r));
 c*=grade.y*(1.-.88*dot(uv-.5,uv-.5));
 c=max(c-.0005,vec3(0.));
 // ACES fitted shoulder, preserve chromaticity through the midtones.
 vec3 a=c*.48;
 vec3 film=(a*(2.51*a+.03))/(a*(2.43*a+.59)+.14);
 float peak=max(.00001,max(a.r,max(a.g,a.b)));
 float white=peak*(2.51*peak+.03)/(peak*(2.43*peak+.59)+.14);
 c=mix(film,white*a/peak,.58*(1.-smoothstep(1.2,6.,peak)));
 c=pow(min(c*.966,vec3(1.)),vec3(.455));
 float grain=fract(52.982*fract(dot(vec2(p)+grade.z,vec2(.06711056,.00583715))))-.5;
 c+=grain*.014*smoothstep(.0,.12,c.r);
 imageStore(dest,p,vec4(c.bgr,1.));
#endif
}
