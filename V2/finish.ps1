$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:TEMP=$env:TMP=$PSScriptRoot
$blender='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
foreach($i in 1..480){
    $file='frames/{0:d4}.bmp' -f $i
    if((Get-Item $file).Length -ne 33177654){throw "Incomplete: $file"}
}
& $blender -b --factory-startup --python-exit-code 1 -P sound.py
if($LASTEXITCODE){throw 'Audio synthesis failed'}
foreach($key in '0001','0120','0240','0360','0480'){
    ffmpeg -y -loglevel error -i "frames/$key.bmp" -frames:v 1 "Umbra_V2_$key.png"
    if($LASTEXITCODE){throw "Still export: $key"}
}
ffmpeg -y -hide_banner -loglevel error -framerate 24 -start_number 1 -i frames/%04d.bmp -i Undertow.wav -t 20 -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -preset fast -crf 13 -maxrate 105M -bufsize 210M -threads 16 -g 48 -c:a aac -b:a 320k -movflags +faststart -metadata title="UMBRA V2" Umbra_V2_4K.mp4
if($LASTEXITCODE){throw 'Encoding failed'}
ffprobe -v error -count_frames -show_entries stream=codec_name,width,height,pix_fmt,avg_frame_rate,duration,nb_read_frames,bit_rate,sample_rate,channels -of json Umbra_V2_4K.mp4 | Tee-Object -FilePath probe.json
