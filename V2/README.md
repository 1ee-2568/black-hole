# UMBRA V2｜暗界

播放 `Umbra_V2_4K.mp4`。原生 3840×2160，24 fps，共 480 格，20 秒。H.264 8-bit SDR，BT.709，yuv420p，faststart。音軌由本目錄的 `sound.py` 重新合成原創配樂 Undertow，48 kHz，雙聲道。

## 看圖與比較

* `Umbra_V2_0001.png`、`Umbra_V2_0120.png`、`Umbra_V2_0240.png`、`Umbra_V2_0360.png`、`Umbra_V2_0480.png` 是從原始序列無損轉存的 4K 圖片。
* `Decoded.jpg` 是成片解碼後與 V1 的比較，左 V1、右 V2。`Infall.jpg` 依時間由左至右、由上至下，放大檢視約第 10 秒的墜落。
* `Studies` 內的 A、B、C、D 是四輪測試；各輪 JPG 左為 V1、右為該輪。第一輪重設光色與尺度；第二輪調整密度和墜落；第三輪加入離盤細絲；第四輪修正遮擋、亮團與輝光。`preview.mp4` 是正式渲染前的低解析檢查版。

## 在 Blender 5.3.1 調整

直接開 `Umbra_V2.blend`。Layout 工作區的球與圓環是構圖導引，Rendering 工作區封裝第 240 格。移到要看的格，在 Scripting 工作區 `Preview.py` 文字編輯器內按 Alt-P，會用目前的相機與自訂參數產生預覽。F12 使用一般渲染引擎，不會執行此 GPU 渲染器。

* 在 Orbit 相機上編輯位置、旋轉及焦距關鍵格；原點是黑洞，XY 為盤面，1 單位是史瓦西半徑。保持透視投影、水平感光元件、16:9、朝向原點，避免進到吸積盤或正好與盤面共平面。不支援鏡頭偏移或其他網格的遮擋。
* 相機物件屬性 → 自訂屬性：`emission` 盤亮度、`speed` 差動旋轉、`sky` 星空、`ring` 光子環增光、`bloom` 輝光、`exposure` 曝光。修改後記得存檔。
* 細絲軌跡與亮度在 `horizon.glsl` 的 `streams`、`corona`；曲線及光暈在 `post.glsl`。工程內嵌腳本快照，重渲以同目錄的外部檔案為準。單獨複製整個 V2 資料夾即可重渲，不需要 V1。

## 重渲（PowerShell，工作目錄設為 V2）

```powershell
$B='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
$env:TEMP=$env:TMP=$PWD.Path
& $B -b Umbra_V2.blend --python-exit-code 1 -P render.py -- test 1280 16 1 120 240 360 480
& $B -b Umbra_V2.blend --python-exit-code 1 -P render.py -- frames 3840 48 1-480 *> rerender.log
powershell -ExecutionPolicy Bypass -File finish.ps1
```

`--` 後為資料夾、寬度、取樣數、格號或範圍。每格先寫 `.part`，完成後才改名；續跑會略過已有的同尺寸 BMP。調參重渲前請把 `frames` 改名備份，或指定其他輸出目錄。原生序列約 14.83 GiB。`finish.ps1` 會檢查完整性並從 `frames` 覆寫同名 PNG、WAV、MP4 及 probe.json。需 FFmpeg 與 ffprobe 在 PATH。

若需重建預設相機與場景，請在新的專案副本執行 `& $B -b --factory-startup -P render.py -- test 1280 16 1`，會**覆寫**該副本的 `Umbra_V2.blend`。完成編碼之後，以 `& $B -b Umbra_V2.blend -P pack.py` 封裝圖片與文字。

## 計算與風格化

* 史瓦西靜止觀察者，取 u=Rs/r，在守恆軌道平面用 RK4 解 `u''=1.5u²-u`，最大角步長 0.062 弧度，最多 256 步。在穿盤角縮步，逐次疊合發射與遮擋。星空由逃逸方向取樣，臨界衝擊參數為 3√3/2。48 次亞像素與快門內聯合取樣，RGBA16F 中間影像，八級降採樣光暈，ACES 擬合曲線混合色相保留，再轉 SDR。
* 盤面使用雙相位克卜勒剪切、扭曲雜訊及隨時間向內加速的亮團。盤面墜落經穿盤交點求值；額外的離盤亮絲是以衝擊參數及影像方位角製作的投影特效，經前景遮擋，並非視界內發出的光。
* 無自旋、光行延遲或完整磁流體模擬。溫度、都卜勒、紅移、臨界環亮度和強放大區星光衰減經美術調整。高階像與遠方小星仍可能輕微閃動；薄盤側視時，部分氣流會受前景遮擋。
