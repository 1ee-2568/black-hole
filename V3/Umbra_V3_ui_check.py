import bpy
from pathlib import Path
root=Path(__file__).resolve().parent
label=Path(bpy.data.filepath).stem
def shoot():
    win=bpy.context.window_manager.windows[-1]
    with bpy.context.temp_override(window=win):
        print('Workspace',win.workspace.name,win.screen.name,flush=True)
        if bpy.context.screen.is_animation_playing:
            bpy.ops.screen.animation_cancel(restore_frame=False)
        print('Displayed frame',bpy.context.scene.frame_current,flush=True)
        bpy.ops.screen.screenshot(filepath=str(root/'Studies'/(label+'_UI.png')))
    bpy.ops.wm.quit_blender()
def start():
    if not label.endswith('Kerr'):
        bpy.context.scene.frame_set(240)
        with bpy.context.temp_override(window=bpy.context.window_manager.windows[0]):
            bpy.ops.screen.animation_play()
    bpy.app.timers.register(shoot,first_interval=2.0)
def load():
    bpy.ops.wm.open_mainfile(filepath=str(root/(label+'.blend')),load_ui=True)
    bpy.app.timers.register(start,first_interval=1.)
bpy.app.timers.register(load,first_interval=1.)
