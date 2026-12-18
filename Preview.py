# UMBRA | Go to any frame, then Alt-P in this text editor.
# The result is shown in the Rendering workspace.
import bpy
from pathlib import Path

def preview():
    root=Path(bpy.path.abspath("//"))
    file=root/"render.py"
    fr=bpy.context.scene.frame_current
    config=["Lookdev","1280","12",str(fr)]
    exec(compile(file.read_text(encoding="utf8"),str(file),"exec"),
         {"__file__":str(file),"lookdev_args":config})
    image=bpy.data.images.load(str(root/"Lookdev"/("%04d.bmp"%fr)),check_existing=True)
    image.reload()
    for area in bpy.data.screens["Rendering"].areas:
        if area.type=="IMAGE_EDITOR":
            area.spaces.active.image=image
    if not bpy.app.background:
        bpy.context.window.workspace=bpy.data.workspaces["Rendering"]
preview()
