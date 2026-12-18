$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:TEMP=$env:TMP=$PSScriptRoot
foreach($i in 1..480){
    $file='Frames/Umbra_V3_{0:d4}.bmp' -f $i
    if((Get-Item $file).Length -ne 33177654){throw "Incomplete: $file"}
}
ffmpeg -y -loglevel error -framerate 24 -start_number 1 -i Frames/Umbra_V3_%04d.bmp -i Umbra_V3_Undertow.wav -t 20 -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -preset fast -crf 12 -maxrate 105M -bufsize 210M -threads 16 -g 48 -c:a aac -b:a 320k -movflags +faststart -metadata title="UMBRA V3 | Kerr" Umbra_V3_4K.mp4
if($LASTEXITCODE){throw 'Encoding failed'}
ffprobe -v error -count_frames -show_entries stream=codec_name,width,height,pix_fmt,avg_frame_rate,duration,nb_read_frames,bit_rate,sample_rate,channels -of json Umbra_V3_4K.mp4 | Tee-Object -FilePath Umbra_V3_ffprobe.json
if($LASTEXITCODE){throw 'Probe failed'}
python Umbra_V3_review.py final
if($LASTEXITCODE){throw 'Review failed'}
