# UMBRA｜暗界

20 秒原創鏡頭。開啟 `Umbra_4K.mp4`；`Umbra_0001.png`、`Umbra_0210.png`、`Umbra_0340.png`、`Umbra_0480.png` 是原生 3840×2160 靜幀。`Undertow.wav` 是以 `sound.py` 合成的 48 kHz 雙聲道原聲。

## Blender 5.3.1

保留本資料夾的相對位置。開啟 `Umbra.blend`，Layout 是定位用的陰影球、盤面半徑線及有關鍵格的相機。Rendering 工作區內嵌第 210 格。選定時間後，在 Scripting 工作區的 `Preview.py` 文字編輯器按 Alt-P，計算當格的 1280×720 預覽並切到 Rendering。計算核心由 Blender `gpu` 執行，F12 不會啟動此渲染器。程式有內嵌快照，執行時使用同目錄的 `render.py`、`horizon.glsl` 與 `post.glsl`。

* 選 Orbit 相機，調整位置、旋轉、焦距並插入關鍵格。原點為黑洞，XY 為盤面，1 單位為史瓦西半徑。用透視相機，保持距離 >18、瞄準原點，避免正好落在盤面。採水平感光元件寬度，固定 16:9，未讀取鏡頭偏移。
* 相機「物件屬性 → 自訂屬性」：emission 盤面亮度、speed 湍流角速度、ring 臨界環增光、sky 星空亮度、bloom 光暈、exposure 曝光。導引網格只供取景。改好後存檔。

## 重渲

在此資料夾開 PowerShell：

```powershell
$B='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
& $B -b Umbra.blend --python-exit-code 1 -P render.py -- test 1280 12 1 210 340 480
& $B -b Umbra.blend --python-exit-code 1 -P render.py -- frames 3840 32 1-480 *> rerender.log
powershell -ExecutionPolicy Bypass -File finish.ps1
```

參數依序為輸出資料夾、寬度、取樣數、格號或範圍。完成一格後由 `.part` 改名為 BMP；完整同尺寸格會略過。**調參後請改用新資料夾，或先將舊 frames 改名備份**。4K 序列約 14.83 GiB。`finish.ps1` 使用 frames 重製並覆寫同名 PNG、WAV、MP4；需 PATH 上的 FFmpeg、ffprobe。

從零重建：在空的專案副本放入腳本、GLSL 和 README，以 `& $B -b --factory-startup -P render.py -- test 1280 12 1` 建立初始 Umbra.blend（覆寫同名檔）。渲染及編碼後執行 `& $B -b Umbra.blend -P pack.py` 封裝工作區與預覽圖。

## 光學與限制

`horizon.glsl` 以靜止觀察者局部方向求衝擊參數，在每條光線的軌道平面用 RK4 積分 `u''=1.5u²-u`，u=Rs/r。在各次穿盤角縮短步長、計算半透明發射與遮擋，逃逸方向取樣程序星空；臨界值為 3√3/2。固定最大角步長 0.092 弧度，最多 168 步。無自旋、無光行時延遲。都卜勒及紅移採弱化近似；盤為零厚度，差動湍流採雙相位交疊，內落以移動螺旋亮度波表現，非流體模擬。細環有額外增光。HDR 半浮點中間影像經多尺度光暈、色調映射和顆粒轉為 SDR。細星與高階像可能輕微閃動。
