from PIL import Image
import sys
from pathlib import Path
folder=Path(sys.argv[1])
w=int(sys.argv[2]);h=w*9//16
paths=[folder/('%04d.bmp'%int(i)) for i in sys.argv[3:]] or sorted(folder.glob('*.bmp'))
a=Image.new('RGB',(2*w,h*((len(paths)+1)//2)))
for i,p in enumerate(paths):
 a.paste(Image.open(p).resize((w,h),Image.Resampling.LANCZOS),(i%2*w,i//2*h))
a.save(folder.with_suffix('.png'))
