param($folder,$width,$samples,[Parameter(ValueFromRemainingArguments)]$frames)
$ErrorActionPreference='Stop'
$env:TEMP=$env:TMP=$PSScriptRoot
$blender='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
& $blender -b --factory-startup --python-exit-code 1 -P render.py -- $folder $width $samples @frames
if($LASTEXITCODE){exit $LASTEXITCODE}
python sheet.py $folder 640 @frames
