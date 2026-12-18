import bpy
from pathlib import Path

root=Path(__file__).resolve().parent
for file in ['render.py','horizon.glsl','post.glsl','Preview.py','README.md','sound.py']:
    old=bpy.data.texts.get(file)
    if old:bpy.data.texts.remove(old)
    bpy.data.texts.load(str(root/file),internal=True)
for area in bpy.data.screens['Scripting'].areas:
    if area.type=='TEXT_EDITOR':area.spaces.active.text=bpy.data.texts['Preview.py']
for area in bpy.data.screens['Rendering'].areas:
    if area.type=='IMAGE_EDITOR':
        img=bpy.data.images.load(str(root/'Umbra_V2_0240.png'))
        img.pack()
        img.filepath='//Umbra_V2_0240.png'
        area.spaces.active.image=img
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Umbra_V2.blend'))
