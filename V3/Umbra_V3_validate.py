# Executed in renderer namespace. Same GPU source, no disc interception in DIAG.
diag=shader(1,True)
results={}
def stats(x):
    return dict(mean=float(np.mean(x)),rms=float(np.sqrt(np.mean(x*x))),maximum=float(np.max(abs(x))))
def analytical(a,theta,angles):
    if a==0:return np.full_like(angles,math.sqrt(27.))
    # Spherical null orbit constants of Bardeen. Solve beta^2=0 for endpoints.
    def curve(r):
        l=(r*r*(r-3)+a*a*(r+1))/(a*(1-r))
        eta=r**3*(4*a*a-r*(r-3)**2)/(a*a*(r-1)**2)
        return -l/np.sin(theta),eta+np.cos(theta)**2*(a*a-l*l/np.sin(theta)**2)
    def endpoint(inside,outside):
        for _ in range(64):
            m=(inside+outside)*.5
            if curve(m)[1]>0:inside=m
            else:outside=m
        return inside
    left=endpoint(2.6,1+math.sqrt(1-a*a))
    right=endpoint(2.6,4.2)
    r=left+(right-left)*np.sin(np.linspace(0,np.pi/2,200001))**2
    x,y2=curve(r)
    y=np.sqrt(np.maximum(0.,y2))
    return np.interp(np.arccos(np.cos(angles)),np.arctan2(y,x)[::-1],np.hypot(x,y)[::-1])
for a in [0.,.94]:
    theta=np.deg2rad(85.)
    size=720
    angles=(np.arange(size)+.5)*2*np.pi/size
    truth=analytical(a,theta,angles)
    for step in [1.,.5]:
        pix=types.GPUTexture((size,1),format='RGBA32F')
        par=camera(240,size)
        par.update(eye=(0.,np.cos(theta),0.,a),control=(step,0.,1.,0.))
        run(diag,pix,par,True)
        result=rgba(pix)[0]
        error=result[:,0]-truth
        results[f'shadow_a{a}_step{step}']=dict(radius_mean=float(result[:,0].mean()),error_M=stats(error),
            relative_max=float(np.max(abs(error/truth))),max_abs_H=float(result[:,1].max()),unresolved=int(result[:,2].sum()))
    lo=1.+math.sqrt(1-a*a);hi=9.
    for _ in range(65):
        r=.5*(lo+hi)
        if r*r-6*r+8*a*math.sqrt(r)-3*a*a>0:hi=r
        else:lo=r
    results[f'isco_{a}']=dict(analytic=isco(a),epicycle_root=r,abs_error=abs(r-isco(a)))
W=960;H=540
tex=types.GPUTexture((W,H),format='RGBA32F')
out=types.GPUTexture((W,H),format='RGBA8')
standard=shader(12)
for fr in (1,240,480):
    par=camera(fr,W)
    par.update(control=(1.,0.,0.,0.))
    run(diag,tex,par,True)
    data=rgba(tex)
    results[f'invariant_{fr}']=dict(max_abs_H=float(np.max(data[:,:,1])),unresolved=int(np.sum(data[:,:,3]<0)),
        max_before_radial_correction=float(np.max(data[:,:,3])),rays=W*H,max_steps=int(data[:,:,2].max()))
    run(diag,tex,dict(par,control=(1.,0.,0.,1.)),True)
    sample=rgba(tex).reshape(-1,4)
    print('WORST u,H,p,pre',sample[np.argmax(sample[:,1])],np.percentile(sample[:,1],[50,90,99,99.9]))
    run(standard,tex,par)
    original=rgba(tex)[:,:,:3]
    display1=display(tex,out)[:,:,:3].astype('f')
    par.update(control=(.5,0.,0.,0.))
    run(standard,tex,par)
    refined=rgba(tex)[:,:,:3]
    display2=display(tex,out)[:,:,:3].astype('f')
    diff=display1-display2
    results[f'convergence_{fr}']=dict(linear_rel_L2=float(np.linalg.norm(refined-original)/np.linalg.norm(refined)),
        display_MAE_255=float(abs(diff).mean()),display_RMSE_255=float(np.sqrt(np.mean(diff**2))),
        display_max_255=float(np.max(abs(diff))),percent_gt_2=float((abs(diff)>2).mean()*100))
print(json.dumps(results,indent=2))
Path(prefix+'validation.json').write_text(json.dumps(results,indent=2),encoding='utf8')
