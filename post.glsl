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
 vec3 halo=texture(s1,uv).rgb*.055+texture(s2,uv).rgb*.043+texture(s3,uv).rgb*.04+texture(s4,uv).rgb*.038+texture(s5,uv).rgb*.032+texture(s6,uv).rgb*.024;
 for(int j=-24;j<=24;j++)halo+=texture(s3,uv+vec2(float(j)*.004,0.)).rgb*.00078;
 c+=grade.x*halo*max(base.a,smoothstep(.003,.17,c.r));
 c*=grade.y*(1.-.75*dot(uv-.5,uv-.5));
 c=max(c-.0035,vec3(0.));
 c=pow(c/(1.+c),vec3(.49));
 float grain=fract(52.982*fract(dot(vec2(p)+grade.z,vec2(.06711056,.00583715))))-.5;
 c+=grain*.014*smoothstep(.0,.12,c.r);
 imageStore(dest,p,vec4(c.bgr,1.));
#endif
}
