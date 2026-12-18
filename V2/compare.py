import sys
from pathlib import Path
from PIL import Image
d=Path(sys.argv[1])
ids=[int(i) for i in sys.argv[2:]] or [1,120,240,360,480]
w=512;h=288
sheet=Image.new('RGB',(2*w,len(ids)*h))
for y,i in enumerate(ids):
 for x,folder in enumerate([Path('../frames'),d]):
  with Image.open(folder/f'{i:04}.bmp') as img:
   sheet.paste(img.resize((w,h),Image.Resampling.LANCZOS),(w*x,h*y))
sheet.save(d.with_suffix('.jpg'),quality=95)
