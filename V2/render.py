import bpy,gpu,sys,time,math,struct,os
from mathutils import Vector,Quaternion
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent
os.chdir(root)
args=globals().get('lookdev_args') or sys.argv[sys.argv.index('--')+1:]
folder=Path(args[0])
folder.mkdir(exist_ok=True)
W=int(args[1]); H=W*9//16
N=int(args[2])
frames=[i for a in args[3:] for i in range(int(a.split('-')[0]),int(a.split('-')[-1])+1)]
s=bpy.context.scene
def setup():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 global s
 s=bpy.context.scene
 s.name="UMBRA | Schwarzschild • Rs = 1"
 s.render.resolution_x=3840;s.render.resolution_y=2160;s.render.fps=24
 s.frame_end=480
 bpy.ops.object.camera_add()
 cam=s.camera=bpy.context.object
 cam.name="Orbit | animated observer"
 cam.rotation_mode='QUATERNION'
 for k,v in dict(emission=1.,speed=1.15,ring=1.2,sky=1.,bloom=1.,exposure=1.).items():
  cam[k]=v
  cam.id_properties_ui(k).update(min=0.,soft_max=4.)
 for frame in [1,*range(20,480,20),480]:
  t=(frame-1)/479
  f=t*t*(3-2*t)
  r=64.-41.*(.60*t+.40*f)
  a=-1.72+.34*(.55*t+.45*f)
  e=math.radians(11.-8.7*math.sin(2.11*t)**2)
  cam.location=Vector((math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)))*r
  cam.rotation_quaternion=(-cam.location).to_track_quat('-Z','Y')@Quaternion((0,0,1),math.radians(9.-16.*f))
  cam.data.lens=67.5+9.5*f
  cam.keyframe_insert('location',frame=frame)
  cam.keyframe_insert('rotation_quaternion',frame=frame)
  cam.data.keyframe_insert('lens',frame=frame)
 def proxy(name,c):
  ob=bpy.context.object;ob.name=name;ob.color=c;ob.hide_render=True
 bpy.ops.mesh.primitive_uv_sphere_add(radius=2.598)
 proxy("Shadow | apparent radius",(0,0,0,1))
 for i,r in enumerate([3.,3.6,4.5,6.,8.,11.,15.,18.]):
  bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=.025,major_segments=192,minor_segments=6)
  proxy("Disc guide | %.1f Rs"%r,(1.,.62/(1+i),.09,1))
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':
   view=area.spaces.active
   view.region_3d.view_perspective='CAMERA'
   view.shading.color_type='OBJECT'
   view.overlay.show_floor=False
   view.clip_end=500
 bpy.ops.object.select_all(action='DESELECT')
 cam.select_set(True);bpy.context.view_layer.objects.active=cam
 for file in ['render.py','horizon.glsl','post.glsl','README.md']:
  if Path(file).exists():bpy.data.texts.load(str(root/file),internal=True)
 s.frame_set(1)
 s.render.use_file_extension=True
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(root/'Umbra_V2.blend'))
if not bpy.data.filepath:setup()
if bpy.app.background:gpu.init()
G=gpu.types
def make(name,defines,ins,unif,fmt='RGBA16F'):
 i=G.GPUShaderCreateInfo()
 i.local_group_size(8,8)
 for k in unif:i.push_constant('VEC4',k)
 for idx,k in enumerate(ins):i.sampler(idx,'FLOAT_2D',k)
 i.image(0,fmt,'FLOAT_2D','dest',qualifiers={'WRITE'})
 i.compute_source(defines+'\n'+Path(name+'.glsl').read_text(encoding='utf8'))
 return gpu.shader.create_from_info(i)
names=['src']+['s'+str(i) for i in range(1,9)]
ray=make('horizon','#define SAMPLES '+str(N),[],['origin','rightV','upV','forwardV','params','dEye','dRight','dUp','dForward'])
small=make('post','#define SMALL',['src'],[])
post=make('post','',names,['grade'],'RGBA8')
levels=[G.GPUTexture((max(1,W>>k),max(1,H>>k)),format='RGBA16F') for k in range(9)]
for tex in levels:
 tex.filter_mode(True)
 tex.extend_mode('EXTEND')
out=G.GPUTexture((W,H),format='RGBA8')
def draw(sh,tex,inputs,**values):
 sh.image('dest',tex)
 for key,v in values.items():sh.uniform_float(key,v)
 for name,item in zip(names,inputs):sh.uniform_sampler(name,item)
 gpu.compute.dispatch(sh,(tex.width+7)//8,(tex.height+7)//8,1)
def render(frame):
 s.frame_set(frame-1)
 prev=s.camera.matrix_world.copy()
 s.frame_set(frame+1)
 delta=(s.camera.matrix_world-prev)*.5
 s.frame_set(frame)
 cam=s.camera
 m=cam.matrix_world
 eye=m.translation
 step=cam.data.sensor_width/cam.data.lens/W
 right,up,back=[tuple(v.normalized()) for v in m.to_3x3().col]
 draw(ray,levels[0],[],origin=(*eye,step*eye.length),rightV=(*right,step),upV=(*up,0.),forwardV=(*(-v for v in back),(frame-1)/24.),params=tuple(cam[x] for x in ['emission','speed','ring','sky']),dEye=tuple(delta.col[3]),dRight=tuple(delta.col[0]),dUp=tuple(delta.col[1]),dForward=tuple(-delta.col[2]))
 for k in range(1,9):draw(small,levels[k],[levels[k-1]])
 draw(post,out,levels,grade=(cam['bloom'],cam['exposure'],float(frame),math.log2(3840/W)))
 return np.asarray(out.read())
size=W*H*4
header=struct.pack('<2sIHHIIIIHHIIIIII',b'BM',54+size,0,0,54,40,W,H,1,32,0,size,0,0,0,0)
start=time.perf_counter()
for fr in frames:
 target=folder/('%04d.bmp'%fr)
 if not globals().get('lookdev_args') and target.exists() and target.stat().st_size==size+54:continue
 t=time.perf_counter()
 data=render(fr)
 tmp=target.with_suffix('.part')
 with tmp.open('wb') as stream:
  stream.write(header)
  stream.write(data)
 tmp.replace(target)
 print('Frame %04d %.4fs elapsed %.3fs'%(fr,time.perf_counter()-t,time.perf_counter()-start),flush=True)
