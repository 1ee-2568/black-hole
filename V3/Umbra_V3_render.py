import sys, os, math, struct, json, time
from pathlib import Path
import numpy as np
import bpy,gpu
from mathutils import Vector,Quaternion
root=Path(__file__).resolve().parent
os.chdir(root)
args=sys.argv[sys.argv.index('--')+1:]
prefix='Umbra_V3_'
scene=bpy.context.scene
if not bpy.data.filepath:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name='Kerr | M = 1'
    scene.render.resolution_x=3840
    scene.render.resolution_y=2160
    scene.render.fps=24
    scene.frame_end=480
    bpy.ops.object.camera_add()
    camera=scene.camera=bpy.context.object
    camera.name='Observer | BL coordinates via spherical proxy'
    camera.rotation_mode='QUATERNION'
    for k,value in dict(spin=.94,mass_solar=5.e9,mdot_solar_year=.35,outer_radius=160.,M_per_frame=1.25,exposure=.32).items():
        camera[k]=value
    camera.id_properties_ui('spin').update(min=0.,max=.998)
    for frame in [-11,1,*range(13,480,12),480,492]:
        f=(frame-1)/479
        ease=f*f*(3-2*f)
        r=131.-91.*(.68*f+.32*ease)
        a=-1.72+.32*(.5*f+.5*ease)
        e=math.radians(10.-7.9*math.sin(1.92*f)**2)
        camera.location=Vector((math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)))*r
        camera.rotation_quaternion=(-camera.location).to_track_quat('-Z','Y')@Quaternion((0,0,1),math.radians(8.-13.*ease))
        camera.data.lens=66.+5.*ease
        camera.keyframe_insert('location',frame=frame)
        camera.keyframe_insert('rotation_quaternion',frame=frame)
        camera.data.keyframe_insert('lens',frame=frame)
    scene.frame_set(240)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(prefix+'Kerr.blend')))
cam=scene.camera
spin=cam['spin']
def isco(a):
    z=1+(1-a*a)**(1/3)*((1+a)**(1/3)+(1-a)**(1/3))
    w=math.sqrt(3*a*a+z*z)
    return 3+w-math.sqrt(max(0.,(3-z)*(3+z+2*w)))
def cum(y,x):
    return np.r_[0.,np.cumsum((y[1:]+y[:-1])*.5*np.diff(x))]
def tables(a):
    ri=isco(a)
    rh=1+math.sqrt(1-a*a)
    r=np.geomspace(ri,cam['outer_radius'],8192)
    den=r**.75*np.sqrt(r**1.5-3*np.sqrt(r)+2*a)
    E=(r**1.5-2*np.sqrt(r)+a)/den
    L=(r*r-2*a*np.sqrt(r)+a*a)/den
    om=1/(r**1.5+a)
    red=E-om*L
    G=6.67430e-11;c=299792458.;sun=1.98847e30
    mass=cam['mass_solar']*sun
    mdot=cam['mdot_solar_year']*sun/31557600
    unit=mdot*c**6/(4*np.pi*G**2*mass**2)
    flux=unit*1.5*np.sqrt(r)*om**2/(r*red**2)*cum(red,L)
    T=(np.maximum(0.,flux)/5.670374419e-8)**.25
    print('ISCO %.12f E %.12f L %.12f Tmax %.4f K at %.6f M, M time %.4f s'%(ri,E[0],L[0],T.max(),r[T.argmax()],G*mass/c**3),flush=True)
    # Residual heat inside ISCO, specified as a fraction of local peak flux.
    f=np.linspace(0.,1.,8192)
    rp=rh+(ri-rh)*np.clip(f,.0001,.999)
    D=rp**2-2*rp+a*a; P=E[0]*(rp**2+a*a)-a*L[0]
    ur=-np.sqrt((1-E[0]**2)*((ri-rp)/rp)**3)
    ut=((rp**2+a*a)*P/D+a*(L[0]-a*E[0]))/rp**2
    up=(a*P/D+L[0]-a*E[0])/rp**2
    inner=np.zeros((2,8192,4),dtype=np.float32)
    inner[0,:,0]=T
    inner[1,:,0]=T.max()*(.03*16*f*f*(1-f)**2)**.25
    for j,z in enumerate([ut,up],1):
        adv=cum(z/ur,rp)
        inner[1,:,j]=adv-adv[4096]
    return inner,(ri,E[0],L[0],cam['outer_radius'])
def spectrum():
    data=np.loadtxt(prefix+'CIE.csv',delimiter=',')
    wl=data[:,0]*1.e-9
    T=np.geomspace(300.,2.e6,4096)
    B=(2*6.62607015e-34*299792458.**2/wl**5)/np.expm1(.01438776877/(T[:,None]*wl))
    cmf=data[:,1:].copy()
    cmf[[0,-1]]*=.5
    xyz=B@cmf*1.e-9
    rgb=xyz@np.array([[3.2404542,-1.5371385,-.4985314],[-.969266,1.8760108,.041556],[.0556434,-.2040259,1.0572252]]).T
    white=np.interp(15000.,T,xyz[:,1])
    return np.column_stack((rgb/white,np.ones(len(T)))).astype('f').reshape(1,-1,4)
gpu.init()
types=gpu.types
def texture(data):
    tex=types.GPUTexture((data.shape[1],data.shape[0]),format='RGBA32F',data=types.Buffer('FLOAT',data.shape,data))
    tex.filter_mode(True)
    tex.extend_mode('EXTEND')
    return tex
texData,model=tables(spin)
thermal=texture(texData)
spec=texture(spectrum())
def shader(samples,diag=False):
    i=types.GPUShaderCreateInfo()
    i.local_group_size(8,8)
    for name in ['eye','axisX','axisY','axisZ','velocity','discData','control','drift']:i.push_constant('VEC4',name)
    if not diag:
        i.sampler(0,'FLOAT_2D','thermal')
        i.sampler(1,'FLOAT_2D','spec')
    i.image(0,'RGBA32F','FLOAT_2D','dest',qualifiers={'WRITE'})
    i.compute_source('#define SAMPLES %d\n'%samples+('#define DIAG\n' if diag else '')+Path(prefix+'kerr.glsl').read_text(encoding='utf8'))
    return gpu.shader.create_from_info(i)
def filmshader():
    i=types.GPUShaderCreateInfo()
    i.local_group_size(8,8)
    i.sampler(0,'FLOAT_2D','src')
    i.image(0,'RGBA8','FLOAT_2D','dest',qualifiers={'WRITE'})
    i.push_constant('FLOAT','exposure')
    i.compute_source(Path(prefix+'sensor.glsl').read_text(encoding='utf8'))
    return gpu.shader.create_from_info(i)
sensor=filmshader()
def unit(x):return x/np.linalg.norm(x)
def camera(fr,W):
    def position(i):
        scene.frame_set(i)
        return np.array(cam.matrix_world.translation)
    dt=cam['M_per_frame']
    i=max(fr-1,1); j=min(fr+1,480)
    later=position(j)
    rotJ=cam.rotation_quaternion.copy()
    lensJ=cam.data.lens
    delta=(later-position(i))/((j-i)*dt)
    roll=cam.rotation_quaternion.rotation_difference(rotJ).to_exponential_map().z/((j-i)*dt)
    lens_rate=(lensJ/cam.data.lens-1)/((j-i)*dt)
    pos=position(fr)
    r=np.linalg.norm(pos)
    er=pos/r; ep=unit(np.cross([0,0,1],er)); north=np.cross(er,ep)
    local=np.array([ep,north,er])
    mu=er[2];s=math.sqrt(1-mu*mu);a=spin
    S=r*r+a*a*mu*mu;D=r*r-2*r+a*a;A=(r*r+a*a)**2-a*a*D*s*s
    lapse=math.sqrt(S*D/A)
    v=local@delta
    beta=np.array([(v[0]/r-s*2*a*r/A)*math.sqrt(A/S),v[1]*math.sqrt(S)/r,v[2]*math.sqrt(S/D)])/lapse
    gamma=1/math.sqrt(1-beta@beta)
    # Aim the moving camera at the same local direction as a radial ZAMO camera.
    basis=local@np.array(cam.matrix_world.to_3x3())
    z=basis[:,2]
    z=unit(z+gamma*(gamma*(z@beta)/(1+gamma)-1)*beta)
    y=unit(np.cross(z,basis[:,0]));x=np.cross(y,z)
    step=cam.data.sensor_width/cam.data.lens/W
    return dict(eye=(r,mu,math.atan2(pos[1],pos[0]),spin),axisX=(*x,step),axisY=(*y,.90*dt),
                axisZ=(*z,lens_rate),velocity=(*beta,(fr-1)*dt),discData=model,drift=(v[2],v[1]*s/r,v[0]/(s*r),roll))
def run(sh,tex,params,diag=False):
    sh.image('dest',tex)
    if not diag:
        sh.uniform_sampler('thermal',thermal)
        sh.uniform_sampler('spec',spec)
    for n,v in params.items():
        try:sh.uniform_float(n,v)
        except ValueError:
            if not diag:raise
    gpu.compute.dispatch(sh,(tex.width+7)//8,(tex.height+7)//8,1)
def rgba(tex):
    return np.asarray(tex.read()).reshape(tex.height,tex.width,4).copy()
def display(tex,out):
    sensor.uniform_sampler('src',tex)
    sensor.image('dest',out)
    sensor.uniform_float('exposure',cam['exposure'])
    gpu.compute.dispatch(sensor,(out.width+7)//8,(out.height+7)//8,1)
    return rgba(out)
def bmp(target,arr):
    H,W=arr.shape[:2];size=W*H*4
    header=struct.pack('<2sIHHIIIIHHIIIIII',b'BM',54+size,0,0,54,40,W,H,1,32,0,size,0,0,0,0)
    tmp=target.with_suffix('.part')
    with tmp.open('wb') as stream:
        stream.write(header);stream.write(arr)
    tmp.replace(target)
def sequence():
    folder=Path(args[0]);folder.mkdir(exist_ok=True)
    W=int(args[1]);H=W*9//16;N=int(args[2])
    frames=[i for a in args[3:] for i in range(int(a.split('-')[0]),int(a.split('-')[-1])+1)]
    ray=shader(N)
    hdr=types.GPUTexture((W,H),format='RGBA32F')
    out=types.GPUTexture((W,H),format='RGBA8')
    start=time.perf_counter()
    for fr in frames:
        target=folder/(prefix+'%04d.bmp'%fr)
        if target.exists() and target.stat().st_size==W*H*4+54:continue
        t=time.perf_counter()
        par=camera(fr,W)
        par['control']=(1.,{'NoDoppler':1.,'RestFrame':2.}.get(folder.name,0.),0.,0.)
        if folder.name=='Instant':par['axisY']=(*par['axisY'][:3],0.)
        run(ray,hdr,par)
        bmp(target,display(hdr,out))
        print('Frame %04d %.4fs elapsed %.3fs'%(fr,time.perf_counter()-t,time.perf_counter()-start),flush=True)
if args[0]=='probe':
    exec(Path(prefix+'probe.py').read_text(encoding='utf8'))
elif args[0]=='validate':
    exec(Path(prefix+'validate.py').read_text(encoding='utf8'))
else:sequence()
