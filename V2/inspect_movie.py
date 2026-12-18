"""Review copy and motion crops. Needs Pillow, numpy and the adjacent V1 frames for comparison only."""
from pathlib import Path
import subprocess, json
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parent
movie=root/'Umbra_V2_4K.mp4'
with movie.open('rb') as stream:
    start=stream.read(1<<20)
assert 0<start.find(b'moov')<start.find(b'mdat'), 'faststart'
keys=[1,120,240,360,480]
motion=[235,236,237,240,245,250,255,260,265,270,275,280]
sheet=Image.new('RGB',(1024,1440))
sequence=Image.new('RGB',(1200,900))
samples=[]
stats={}
cmd=['ffmpeg','-loglevel','error','-i',str(movie),'-an','-vf','scale=960:540:flags=lanczos:in_color_matrix=bt709','-pix_fmt','rgb24','-f','rawvideo','pipe:1']
with subprocess.Popen(cmd,stdout=subprocess.PIPE) as proc:
    for i in range(1,481):
        buf=proc.stdout.read(960*540*3)
        img=Image.frombytes('RGB',(960,540),buf)
        samples.append(np.array(img.convert('L').resize((320,180)),dtype=np.int16))
        if i in keys:
            row=keys.index(i)
            with Image.open(root.parent/'frames'/f'{i:04}.bmp') as old:
                sheet.paste(old.resize((512,288),Image.Resampling.LANCZOS),(0,row*288))
            sheet.paste(img.resize((512,288),Image.Resampling.LANCZOS),(512,row*288))
            frame=np.asarray(img)
            stats[i]={'all_channels_over_250_percent':float(np.mean(frame.min(2)>250)*100),
                      'shadow_patch_median_rgb':np.median(frame[224:240,476:484],axis=(0,1)).tolist()}
        if i in motion:
            j=motion.index(i)
            sequence.paste(img.crop((280,120,680,345)),(j%3*400,j//3*225))
    assert not proc.stdout.read(1)
    assert proc.wait()==0
diffs=np.abs(np.diff(np.stack(samples),axis=0)).mean((1,2))
stats['adjacent_luma_MAE_min_median_max']=np.percentile(diffs,[0,50,100]).tolist()
stats['max_step_at_frame']=int(np.argmax(diffs)+2)
stats['faststart']=True
print(stats)
(root/'review.json').write_text(json.dumps(stats,indent=2),encoding='utf8')
sheet.save(root/'Decoded.jpg',quality=96,subsampling=0)
sequence.save(root/'Infall.jpg',quality=96,subsampling=0)
