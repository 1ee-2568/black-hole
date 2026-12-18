"""Run with Blender -b Umbra_V3_Kerr.blend -P Umbra_V3_pack.py."""
import bpy, sys
from pathlib import Path
root=Path(__file__).resolve().parent
P='Umbra_V3_'
smoke='--test' in sys.argv
def text(name,content):
    ob=bpy.data.texts.get(name) or bpy.data.texts.new(name)
    ob.clear()
    ob.write(content)
    ob.current_line_index=0
    return ob
def save(file):
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/file),compress=True)
def large_area():
    return max(bpy.context.screen.areas,key=lambda a:a.width*a.height)
def guide(ob):
    for area in bpy.data.screens['Scripting'].areas:
        if area.type=='TEXT_EDITOR':area.spaces.active.text=ob
def main():
    scene=bpy.context.scene
    scene.frame_set(240)
    # WorkSpace changes are deferred to the UI event loop. In background mode
    # configure the already active workspace, instead of queuing a switch.
    if bpy.context.workspace.name!='Rendering':
        bpy.data.workspaces['Rendering'].name='Layout'
        bpy.data.screens['Rendering'].name='Layout'
        bpy.context.workspace.name='Rendering'
        bpy.context.screen.name='Rendering'
    area=large_area()
    area.type='IMAGE_EDITOR'
    editor=area.spaces.active
    img=bpy.data.images.load(str(root/(P+'0240.png')),check_existing=True)
    if not img.packed_file:img.pack()
    img.filepath='//'+P+'0240.png'
    editor.image=img
    editor.use_image_pin=True
    editor.zoom_percentage=26.
    editor.show_region_ui=False
    for name in ['render.py','sensor.glsl','kerr.glsl','validate.py','probe.py','pack.py','review.py','finish.ps1','validation.json']:
        path=root/(P+name)
        text(path.name,path.read_text(encoding='utf-8-sig'))
    note=text(P+'README.md',(root/(P+'README.md')).read_text(encoding='utf-8-sig'))
    guide(note)
    save(P+'Kerr.blend')
def playback():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name='成品播放 | MP4 playback only'
    scene.frame_start=1;scene.frame_end=480
    scene.render.fps=24
    scene.render.resolution_x=3840
    scene.render.resolution_y=2160
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='Standard'
    scene.sync_mode='AUDIO_SYNC'
    bpy.ops.object.camera_add(location=(0,0,5))
    cam=scene.camera=bpy.context.object
    cam.name='播放成品 | Space 播放 · F12 當格'
    film=root/(P+('preview.mp4' if smoke else '4K.mp4'))
    movie=bpy.data.images.load(str(film))
    movie.source='MOVIE'
    cam.data.show_background_images=True
    bg=cam.data.background_images.new()
    bg.source='IMAGE'
    bg.image=movie
    bg.alpha=1.
    bg.show_background_image=True
    bg.display_depth='FRONT'
    bg.frame_method='FIT'
    bg.image_user.frame_start=1
    bg.image_user.frame_duration=480
    bg.image_user.use_auto_refresh=True
    seq=scene.sequence_editor_create()
    strip=seq.strips.new_movie('成片 | H.264',str(film),channel=1,frame_start=1,fit_method='FIT')
    seq.strips.new_sound('Undertow',str(root/(P+'Undertow.wav')),channel=2,frame_start=1)
    scene.render.use_sequencer=True
    assert strip.frame_duration==480
    view=large_area().spaces.active
    view.region_3d.view_perspective='CAMERA'
    view.region_3d.view_camera_zoom=15.
    view.overlay.show_overlays=True
    view.overlay.show_floor=False
    view.overlay.show_cursor=False
    view.overlay.show_axis_x=False
    view.overlay.show_axis_y=False
    view.overlay.show_text=False
    view.overlay.show_outline_selected=False
    view.show_gizmo=False
    cam.select_set(False)
    view.shading.type='SOLID'
    view.shading.show_object_outline=False
    cam.data.passepartout_alpha=1.
    scene.frame_set(1)
    bpy.context.workspace.name='成品播放 | Space'
    guide(text('00_請先閱讀.txt','這是成品播放器，不進行 Kerr 測地線運算。\\n空白鍵播放／暫停，F12 顯示時間軸當格。\\n視窗讀相機背景影片，F12 讀序列編輯器的影片軌。\\n請將 Umbra_V3_4K.mp4 和 Umbra_V3_Undertow.wav 留在本檔旁。\\n物理參數、重算與數據請看 Umbra_V3_Kerr.blend 及 Umbra_V3_README.md。'.replace('\\n','\n')))
    movie.filepath='//'+film.name
    strip.filepath='//'+film.name
    seq.strips_all['Undertow'].sound.filepath='//'+P+'Undertow.wav'
    save(P+('Test.blend' if smoke else '直接看.blend'))
if not smoke:main()
playback()
