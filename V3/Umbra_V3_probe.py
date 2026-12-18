W=3840; H=2160
sh=shader(1)
buffer=types.GPUTexture((W,H),format='RGBA32F')
par=camera(240,W)
def probe(mode):
    run(sh,buffer,dict(par,control=(1.,0.,float(mode),0.)))
    return rgba(buffer)
photons=probe(2)
points=[]
for r in (4,10):
    for side in (1,-1):
        rr=photons[:,:,3]
        mask=abs(rr-r)<.005
        idx=np.unravel_index(np.argmax(np.where(mask,side*photons[:,:,0],-1.e8)),rr.shape)
        points.append(idx)
gas=probe(3)
light=probe(0)
y=light[:,:,:3]@np.array([.2126729,.7151522,.072175],np.float32)
cie=np.loadtxt(prefix+'CIE.csv',delimiter=',')
wave=cie[:,0]*1.e-9
def Y(T):
    b=2*6.62607015e-34*299792458.**2/wave**5/np.expm1(.01438776877/(T*wave))
    return np.trapezoid(b*cie[:,2],wave)
res={'frame':240,'observer':par['eye'],'velocity':par['velocity'],'exposure':cam['exposure'],'points':[]}
for idx in points:
    b,ratio,g,r=map(float,photons[idx])
    ut,up,T,_=map(float,gas[idx])
    omega=1/(r**1.5+spin)
    ref=1/(ut*(1-omega*b))
    res['points'].append(dict(x=int(idx[1]),y=int(H-1-idx[0]),r=r,pt=-1.,pphi=b,ut=ut,uphi=up,
       g=float(g),g_infinity=ref,g_analytic=ref*ratio,Tem=T,Tobs=T*g,Y=float(y[idx]),direct_CIE=Y(T*g)/Y(15000.),
       Y_SI=Y(T*g)))
for i in (0,2):
    a,b=res['points'][i:i+2]
    res['ratios_'+str(i)]=dict(Y=a['Y']/b['Y'],bolometric=(a['Tobs']/b['Tobs'])**4,g4=(a['g']/b['g'])**4)
disk=y[(light[:,:,3]>model[0]) & (light[:,:,3]<=23.)]
res['all_disk_percentiles']=np.percentile(y[light[:,:,3]>model[0]],[50,99,99.9,100]).tolist()
res['Y_percentiles']=np.percentile(disk,[50,99,99.9,100]).tolist()
res['above_unit_exposure_percent']=float(np.mean(disk*cam['exposure']>1)*100)
report=json.dumps(res,indent=2,default=float)
print(report)
Path(prefix+args[1]+'.json').write_text(report,encoding='utf8')
