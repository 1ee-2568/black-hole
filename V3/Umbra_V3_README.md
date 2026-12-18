# UMBRA V3｜Kerr 黑洞可見光成像

## 怎麼看

- 直接播放 `Umbra_V3_4K.mp4`，3840×2160、24 fps、20 秒、480 格。聲音為原創 Undertow，並非天體發出的聲音。
- `Umbra_V3_直接看.blend` 是播放器，開啟時為相機視角，空白鍵播放，F12 顯示當格。相機背景讀影片，F12 由序列編輯器輸出；保留旁邊的 MP4 和 `Umbra_V3_Undertow.wav`。這個檔案不重算測地線。
- `Umbra_V3_Kerr.blend` 是物理工程。以 Blender 5.3.1 開啟並載入檔案 UI，預設 Rendering 工作區顯示內嵌的第 240 格。若畫面太大，游標移到影像上按 Home。切到 Scripting 看程式快照；實際重算用本資料夾的外部程式，並非 F12。
- `Umbra_V3_BeforeAfter.png`：左為先前 V3、右為本次修正。`Umbra_V3_Transfer.png`：左為完整頻移、右為僅保留 lapse 比。`Umbra_V3_Style.png`：右為盤面 g=1 的風格參考；兩種對照都保留相同測地線、像差和發射時間，只修改盤的頻譜。`Umbra_V3_vs_V2.png` 為新版與 V2 同格對照。

## 物理模型

1. **時空與相機**：G=c=M=1，順行自旋 a=0.94。場景相機中心由球座標轉成 Boyer–Lindquist 的 r、θ、φ。從 r=131M 到 40M，遠大於 ISCO 與視界。用 Σ=r²+a²cos²θ、Δ=r²−2r+a²、A=(r²+a²)²−a²Δsin²θ，ZAMO 的 lapse α=√(ΣΔ/A)、拖曳角速度 ω=2ar/A。正交基底順序是 eφ、−eθ、er。由相機軌跡有限差分求相對 ZAMO 的速度，Lorentz 變換光子方向及能量，包含像差。每格跨 1.25 GM/c³，快門 90%，快門內用一階相機軌跡、固定中點速度。20 秒影片約涵蓋 170.67 日座標時間，不是即時播放。
2. **光線**：以未來方向 p_t=−1 正規化，b=pφ，Q 為 Carter 常數。逆向追跡分離的 Kerr 零測地線，Mino 參數 γ、u=1/r、K=Q+(b−a)²。令 D=1−2u+a²u²，P=1+(a²−ab)u²，則 (du/dγ)²=P²−u²DK。角向用去除拖曳的單位球向量 n，n''=a²n_z e_z−(|n'|²+a²n_z²)n；另積分方位角修正 a(1−P/D) 和光行時間 (r²+a²)P/D+ab−a²sin²θ，在 t_emit=t_obs−Δt 取樣。並非固定軌道平面。GPU 單精度變步長 RK4，依動量、離視界及赤道距離縮步，非嵌入式 RK45。用 Hermite 插值找穿盤點、Simpson 積分時間，近視界遠離轉向點時用徑向第一積分校正。u≥1/r₊−0.001 即判俘獲。
3. **熱盤**：質量 5×10⁹ M☉，吸積率 0.35 M☉/年，1 GM/c³=24628.20 秒。Novikov–Thorne 零力矩薄盤，Ω=1/(r^1.5+a)，圓軌道 E、L 見 `tables`。單面通量 F=−[Ṁc⁶/(4πG²M²)]Ω'∫(E−ΩL)dL/[r(E−ΩL)²]，下限 r_ISCO=2.023593104700M。T_eff=(F/σ)^¼，平滑剖面最高 24531.41 K、位置約 2.945M。外緣從 23M 移至 160M，依 NT 通量自然變冷；光學厚、厚度為零，遇到第一個有效穿盤交點即停止，因此近側盤遮住下方次級像。
4. **流動與擾動**：外盤為由 φ−Ωt 平流的隨機場，54M 交疊更新，局部通量乘數 1+0.22 tanh(Z)；Z 是傅立葉模式和多尺度格點雜訊。這是密度／耗散的統計替代模型，不是 GRMHD。ISCO 內用 E=0.818873009315、L=1.938062652486 沿赤道墜落，uʳ=−√[(1−E²)(r_ISCO/r−1)³]，uᵗ、uφ 見 shader 的 disc 函式。以 ∫uᵗ/uʳ dr 和 ∫uφ/uʳ dr 平流兩個模態。在兩端截斷發散的時間表；殘餘熱通量假設為 0.03 F_max × 16f²(1−f)²，f=(r−r₊)/(r_ISCO−r₊)，並非 NT 預言。沒有投影式氣流。
5. **頻移**：g=(−p·u_obs)/(−p·u_em)。圓軌道分母 uᵗ(1−Ωb)，墜落區再減 p_r uʳ。因相機不是無窮遠的靜止觀察者，分子不等於 1。場景左側 b>0 與 Ω 同號，接近側增亮。Iν/ν³ 不變，故 g³Bν(ν/g,T)=Bν(ν,gT)，已含集束，不另乘 g³ 或 g⁴。對所有頻率積分才得到 g⁴；CIE Y 有波段及視覺權重，不是全波段通量。
6. **色彩與曝光**：使用 CIE 1931 2°，360–830 nm、每 1 nm 取樣，Planck 譜積分 XYZ，固定矩陣轉線性 sRGB，4096 格對數溫度查表。所有像素共用 15000 K 黑體 Y 作單位，沒有逐像素白平衡。固定曝光 0.32，Y_out=1−exp[−(0.32Y)^1.35]；線性 RGB 同乘 Y_out/Y，超色域才向等亮度中性點縮短色度，最後 sRGB 編碼。輸出 8-bit SDR、BT.709 矩陣 H.264。無手調暖色、光子環增光、顆粒或 bloom。可見光接近側偏藍白；遠離側仍可高於一萬 K，未刻意染橘。
7. **背景**：沿逃逸方向取樣三層合成黑體星場，溫度與角尺寸為程序設定，並非實測星表。點源具有有限高斯角寬；星點形狀受透鏡、像素及快門共同影響。`Umbra_V3_stars.png` 上半為正常快門，下半為瞬時曝光。背景比盤暗得多，部分方向被盤遮擋。

## 驗證與診斷

`Umbra_V3_validation.json`：無遮擋、遠距觀察者（初始 u=10⁻⁶）、85°、720 個方位，每個方位 23 次二分搜尋。a=0 與 √27M 的最大徑向差 3.60×10⁻⁶ M；a=.94 與 Bardeen 球形光子軌道曲線的最大差 4.59×10⁻⁶ M。ISCO 與徑向本徵頻率平方為零的獨立求根一致。第 1、240、480 格各 960×540 條診斷光線，全程最大 |H|=0.004123，徑向校正前單步最大 0.01044，主要靠近 BL 視界。步長減半影像測試每像素 12 次，三格線性相對 L2 差最大 0.01295%。這是抽樣檢查，不是全片的誤差上界。

`Umbra_V3_Before.json` 和 `Umbra_V3_After.json`：第 240 格、4K 像素中心、瞬時曝光。各取 r=4、10M 的 ±0.005M 窄環中 b 最大及最小的有效像素，Y 是色調映射前的亮度。Y_SI 為 ∫Bλ ȳ dλ（W m⁻² sr⁻¹），未乘 683。`Y_percentiles` 的比較範圍固定為 ISCO 至 23M，依序 p50、p99、p99.9、最大；`all_disk_percentiles` 包含延伸盤。`bolometric` 含兩點實際溫度差，`g4` 假設兩點同溫。

資料來源：CIE 2019, Colour-matching functions of CIE 1931 standard colorimetric observer, DOI 10.25039/CIE.DS.xvudnb9b。`Umbra_V3_CIE.csv` MD5 17cca777db64b17170f06f67ce9d3ab7。

## 重算

在 V3 資料夾的 PowerShell 執行。可修改 Observer 相機物件自訂屬性 spin（0–0.998）、mass_solar、mdot_solar_year、outer_radius、M_per_frame、exposure 及軌跡，保持相機速度低於光速、相機在視界外。改後存檔。程式使用同目錄外部 Python、GLSL 與 CSV，Blender 5.3.1 Vulkan；後製需 PATH 上的 FFmpeg、ffprobe，靜態圖整理需 Python、Pillow 和 NumPy。

```powershell
$B='D:\SteamLibrary\steamapps\common\Blender\blender.exe'
$env:TEMP=$env:TMP=$PWD.Path
& $B -b Umbra_V3_Kerr.blend --python-exit-code 1 -P Umbra_V3_render.py -- probe Check
& $B -b Umbra_V3_Kerr.blend --python-exit-code 1 -P Umbra_V3_render.py -- validate
& $B -b Umbra_V3_Kerr.blend --python-exit-code 1 -P Umbra_V3_render.py -- Test 1280 12 1 240 480
& $B -b Umbra_V3_Kerr.blend --python-exit-code 1 -P Umbra_V3_render.py -- Frames 3840 32 1-480 *> rerender.log
powershell -ExecutionPolicy Bypass -File Umbra_V3_finish.ps1
& $B -b Umbra_V3_Kerr.blend --python-exit-code 1 -P Umbra_V3_pack.py
```

輸出資料夾、寬度、取樣數、格號或範圍依序放在 `--` 之後。完整 BMP 會跳過，`.part` 可續跑，調參重算前請先備份改名 Frames。`NoDoppler`、`RestFrame`、`Instant` 是對照專用輸出目錄名。`finish` 和 `pack` 會覆寫同名成品與工程。若要從零建相機，在副本將 `-b Umbra_V3_Kerr.blend` 改為 `-b --factory-startup` 執行渲染器，會重建同名工程。
