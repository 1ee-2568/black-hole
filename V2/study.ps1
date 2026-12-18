param($dir,$width=1536,$samples=16)
Set-Location $PSScriptRoot
$env:TEMP=$env:TMP=$PSScriptRoot
& 'D:\SteamLibrary\steamapps\common\Blender\blender.exe' -b --factory-startup --python-exit-code 1 -P render.py -- $dir $width $samples 1 120 240 360 480
if($LASTEXITCODE){exit 1}
python compare.py $dir
