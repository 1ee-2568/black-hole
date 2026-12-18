from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
import sys,subprocess
root=Path(__file__).parent
prefix='Umbra_V3_'
def get(folder,i):
    return Image.open(root/folder/f'{prefix}{i:04}.bmp').convert('RGB')
def sheet(frames,folder,width,cols,name):
    h=width*9//16
    img=Image.new('RGB',(cols*width,h*((len(frames)+cols-1)//cols)))
    for j,i in enumerate(frames):
        img.paste(get(folder,i).resize((width,h),Image.Resampling.LANCZOS),(j%cols*width,j//cols*h))
    img.save(root/(prefix+name+'.jpg'),quality=96,subsampling=0)
def compare(a,b,titleA,titleB,name):
    w=1920;h=w*9//16
    img=Image.new('RGB',(w*2,h+66))
    font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',32)
    for j,(source,title) in enumerate([(a,titleA),(b,titleB)]):
        img.paste(source.resize((w,h),Image.Resampling.LANCZOS),(w*j,66))
        ImageDraw.Draw(img).text((w*j+30,16),title,font=font,fill='white')
    img.save(root/(prefix+name+'.png'))
    img.resize((1280,382),Image.Resampling.LANCZOS).save(root/(prefix+name+'.jpg'),quality=96)
if sys.argv[1]=='keys':
    sheet([1,120,240,360,480],'Key',512,2,'Keys')
    main=get('Key',240)
    other=get('NoDoppler',240)
    other.save(root/(prefix+'NoDoppler_0240.png'))
    compare(main,other,'Kerr | Full frequency transfer','Control | Gravitational lapse only','Transfer')
    rest=get('RestFrame',240)
    rest.save(root/(prefix+'RestFrame_0240.png'))
    compare(main,rest,'Physical | Kerr, full transfer','Control | Rest-frame spectrum, g = 1','Style')
    compare(get('Studies/Before/Key',240),main,'Before | V3 frame 240','Revised | V3 frame 240','BeforeAfter')
    compare(main,Image.open(root.parent/'V2'/'Umbra_V2_0240.png'),'V3 | Kerr + thermal emission | Frame 240','V2 | Stylized | Frame 240','vs_V2')
elif sys.argv[1]=='preview':
    sheet([1,54,55,56,120,238,239,240,241,242,360,480],'Preview',400,3,'Motion')
    x=np.stack([np.array(get('Preview',i).convert('L').resize((240,135)),dtype=np.int16) for i in range(1,481)])
    d=np.abs(np.diff(x,axis=0)).mean((1,2))
    print('Preview MAE min median max',np.percentile(d,[0,50,100]),'largest at',int(d.argmax()+2))
elif sys.argv[1]=='final':
    for i in [1,120,240,360,480]:get('Frames',i).save(root/(prefix+f'{i:04}.png'))
    movie=root/(prefix+'4K.mp4')
    with movie.open('rb') as file:
        header=file.read(1024**2)
        assert 0<header.find(b'moov')<header.find(b'mdat')
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',str(movie),'-vf',
        "select='eq(n,0)+eq(n,119)+eq(n,239)+eq(n,240)+eq(n,359)+eq(n,479)',scale=576:324,tile=2x3",
        '-frames:v','1',str(root/(prefix+'Decoded.png'))],check=True)
