# sy-style-100 高密度知识库

> 数字与函数名全部取自 `notes/` 12 份精读笔记。统一口径：10s/30fps/300 帧，设计坐标 1920×1080（y 向下），成片 `--rs 0.633333` → 1216×684。

## 1 一页速查

**渲染契约 8 个 API**

1. `Reel.scene({duration,fps,setup,render,before,after,fonts})`：注册场景，`setup` 只跑一次。
2. `render(t)`：纯函数，只读传入 t；配 `window.__seek(t)` 逐帧抓取。
3. `cues` / `window.__cues`：`[{t,sfx,gain,pan}]`，音画唯一对齐点。
4. `frameKey`：定格片用 `floor(t*12)`；render.js 对 frameKey 场景强制 `--mb 1`。
5. `Reel.RS`：渲染缩放，`W=round(1920*RS)`。
6. `--mb`：子帧数，见各目录 `render.args`，缺省 1。
7. `Reel.canvas2d(parent,{w,h,x,y,scale})`：2D 层，每帧先 `begin()` 复位。
8. `Reel.GL/Post` 与 `Reel.RM(stage,{scene,uniforms})`：两条 GL 入口，后处理链固定。

**命令清单**（仓库根）

`node make.js list|still <id>|style <id>|reel|cover|brand|cues <id>`；`node audio/dumpcues.js`；`python audio/synth.py plan.json out.wav`；industry 成片再 `ffmpeg loudnorm=I=-15:TP=-1:LRA=11`（48kHz、AAC 256k）。

**三条硬规则**

1. 确定性：随机只来自 `hash/noise/floor(t*30)`，`Math.random` 仅允许出现在 setup，否则不可 seek、逐帧闪。
2. 坐标：内部一律设计 px，`K=W/1920`；shader 内 `fc=gl_FragCoord+uJit`（y 向上），转设计坐标 `(fc.x,uRes.y-fc.y)/uK`。
3. 后期与图层：GL 按 6–10 条横带 `scissor+gl.finish()`；2D 覆盖层独立 canvas，每帧自行 clear。

## 2 管线能力矩阵

| 能力 | 提供它的库/风格 | 关键函数 | 何时用 |
|---|---|---|---|
| 2D 光栅/矢量造型 | core、toon.js、variety.js | `canvas2d`、`ink`、`tube`、`vText` | 平面图形、花字、字幕 |
| 一拍二定格 | core `step`、Toon `on2`、各片 `frameKey` | `floor(t*fps)/fps` | 手绘、黏土、拼贴 |
| WebGL 后处理 | gl.js `Post` | `Post(stage,src,{bloom,th,ca,tint})` | 不写 RM 的 2D 合成 |
| 光线步进 SDF | rm.js、chrome/plates/clay/glass/blueprint | `RM.render`、`map()`、`march` | 3D 产品、材质、微距 |
| SDF 玻璃 | glass.js | `sdGlass`、`frosted`、`draw` | 玻璃拟态、液态玻璃 |
| 高度场打光 | collage.js | `makePiece`、`pHeight`、`pShade`、`frame` | 纸拼贴、手账 |
| 点云 | hud.js | `proj`、`points`、`post` | 科技、测绘、安防 |
| DOM 3D | 16 系 | CSS `transform` + `filter:blur` | 真页面、软件界面 |
| 排版相机 | 17 系 | `buildPage`、`camAt`、`wrapCJK` | 数据新闻、长页 |
| 墨密度 | inkwash.js、18 系 | `begin`、`stroke`、`wash`、`seal` | 水墨、国风 |
| 黏土 | clay.js | `make`、`set`、`render`、`boil` | 黏土定格、手作 |
| 蓝图线稿 | blueprint.js | `marchBP`、`overlay`、`dim` | 图纸变实物、工程 |
| 粒子形变 | morph.js | `sample`、`frame`、`tinted` | 粒子字、图形 morph |
| 索引像素 | pixel.js | `P`、`flush`、`bay`、`dep` | 像素游戏、8-bit |

## 3 20 种风格：不可省的三特征

01 手绘：12fps 一拍二 + `uSeed=(f12%97)*.731` 每张重抖 + 3 张 MRT G-buffer（map 200 步、软影 48 步）出线稿/水彩/排线，4.75s 才起镜环绕。
02 等轴：正交无透视（AZ=π/4、EL=.52、SC 76→84）+ 弹簧落地（楼 k210/c15）+ 先凸包阴影、按 ry 远→近排序、半分辨率 lighter 光晕。
03 无限缩放：对数缩放 `Z=exp(f)`（4 层 log 合计 6.73）+ 每层只留一个门 + 回环到 A 层无缝闭环。
04 线条：912 根线共用一条高度场 + `off=(k-5.5)*6*(1-m)` 聚散 + 单一金 `#e8c480` 走 lighter。
05 Studio：单一 cyc 影棚（W3.4/RC1.9）+ 3 色块 5 物件 + 体积守恒挤压 `q.y/=sq; q.xz*=sqrt(sq)` 与 ap 6→14 浅景深。
06 粒子：N=12000、2px 采样取 38% 边缘 + 错峰 0.045 + 三层 blur(14/4/0)，唯一爆散 6.95s。
07 贴纸：先排 3560×1700 大板再移相机（z 1→.66）+ 24+12 向白边 border18 + land .22 内 1.35→1 挤压。
08 HUD：5–8 万结构线点云 + 六件套 `boot` 依次上电 + 扫描 260px/s，6.25s 锁定 220→46。
09 拼贴：ALB/PRP/LFT 三画布 + 高度 16px/抬升 130 + 20 步×1.29 软影与 8 向×2 AO，12fps 抽帧。
10 玻璃：单 pass `sdGlass` 8 形 smin + bevel `min(Rb,40)*1.5*(1-tt)^2.4` + 12 tap 霜化与 ±.09 边缘色散。
11 包豪斯：20 块 0.028 半厚板用 slab+2D SDF（8 步）求交 + 弹簧翻面 k170/c15 + 6.5s 对齐时光圈/DOF 归零。
12 Synthwave：110 步高度场 + 26 条带太阳 + 网格线宽 `.025+hit*.0016`，叠 240 行 VHS 与 ±3.5px 色差。
13 像素：304×171 + 11 条 ramp + 8 层 `dep` 门控光照，4×4 Bayer 抖动、×4 近邻输出。
14 液态：18 个椭球 smin .42 + 140 步、40 步反射 + thinFilm 虹彩，5.04s 起 morph 成播放符号。
15 综艺：6 材质 140 步 + 花字三层描边 .34/.2/.075 与 10 层挤出 + `punch=amt*exp(-7Δt)` 同驱变焦/闪光/曝光。
16 真页面：五面板 Z=30/-70/0/-40/90 + CSS blur 伪造 DOF + 3.72s 一次真点击（压下 .94、涟漪 120px）后推入监视器 1.55。
17 数据新闻：1600×2600 单页一次预渲染 + 10 个相机关键帧读版 + `multiply` 荧光笔，最后拉远到 z .41 露整版。
18 水墨：单 FS 5 层 `layerInk`（层深 70/44/27/16/8.5）+ 墨密度 `k=.22+.5mott*body` + 朱印 84px 用 `destination-out` 刻字。
19 黏土：12fps `frameKey` + `boil` 噪声 `uFrame*1.37` + 指纹同心环与 `uFlick` ±1.75% 曝光闪。
20 蓝图：`marchBP` 160 步记录归一化近失出轮廓 + `uScan` 三态 0.008 宽混合 + 2D 标注 overlay（FOC 4.2）。

## 4 时间轴与节奏

- **120 BPM**：BEAT=.5s、BAR=2.0s；10s=20 拍/5 小节，15s=30 拍/7.5 小节。11 号以 `B=0.5`、`FIN=6.5`（第 13 拍）对齐；音乐按 `bars=round(dur/2)`、`b0=round(t0/2)` 切小节。
- **10s 模板**：0–0.4 留白 → 0.5–2.5 生成主体 → 2.5–4.5 二次生长 → 4.5–7.5 钩子 → 7.5–10 收字并留 2s 余韵；06–10 收紧为 6–8s 唯一钩子、8s 后只收束。
- **钩子分布**：10s 片多在 2.0–7.5s（01 4.75、05 3.4–5.7、06 6.95、08 6.25、11 6.5、13 5.7、14 5.04、15 7.25），16 系 3.75 点击成片、18 落印 8.15、17 拉远 9.4 属后置；15s 片主力 6.8–9.5s（01c 9.0、02a 9.05、04c 6.8、05a 7.68、15c 5.75、16c 8.9、20a 8.6），服务型单钩可推到 11–13.6s（03b 11.05、11c 13.0、09c 13.6）。
- **10→15 秒补法**：开头整体放慢 1s 建场；中段插 2–3s 独立动作段（跑回、咬一口、夜场）；优先加角色/第二动作，其次加第二层信息（5 个标注、4 枚日期章、3 条 callout）；不要整体放慢，慢镜只用于一个 0.5s 强调点。
- **缓动**：结构生成用 spring/outBack，长镜头一律 `E.inOutSine`，冲击用指数衰减（`exp(-(dt/.055)^2)`），线性只给机械匀速（03 的 log 缩放）。

## 5 声音

- **91 个音效** = 基础 27（whoosh/impact/ticks/click/ding/pop…）+ EXTRA 37（block/sticker/paper/tape/vhs/morph…）+ 卡通行业 16（tip/yawn/steamwhistle/wood…）+ 动画环境 6（rainloop/step_soft/birds…）+ 爵士 5（heart/knock/honk/check/vibe_up）。
- **7 个代表参数**：kick 正弦 155→46Hz（τ.035）×.22s + 2.5kHz click 4ms、tanh 1.4；bell FM 调制比 3.5、`3.2*bright*e^(-t/.35)`、主包络 .7s；whoosh bp 300→6000Hz .55s、`t^1.5*e^-((t-.85)²/.05)`；riser `200*40^t`×`t²*.7` + 正弦 `200*8^t`×`t³*.18`；clap 0/11/22ms 三段、900–4000Hz 带通；sparkle E7/B7/G#7/E8 四 bell 间隔 60ms、增益 .12；sidechain `1-.55*exp(-n/SR/.18)`，四踩 kick 必挂 .35–.7。
- **mus 结构**：统一 `(M,tb,name,root,tones,bi)`；PROG Am→F→C→G 四小节，`chord_ext` C/F 加 11 半音、其余加 10；drums+bass+harmony（三重 detune ±.012）+lead；`bi` 奇偶做变奏。
- **响度**：48kHz 单声道、四总线；两遍渲染按中位 RMS 自动 gain（clip .5–2.8）；总混 RMS .16、`tanh(x*1.2)/1.2`、峰值 .84、`tp_limit(-2.4dBTP)`。reel/style 不做 LUFS；industry 走 `loudnorm I=-15 TP=-1 LRA=11`。

## 6 20 个可搬走的技巧

1. `inkStart()` 按世界坐标排序落笔（`1.55+(pos.x+1.4)*.2+…`）：线按人作画顺序长，不是整屏淡入。
2. `box()` 只画 `nry>0` 的两侧面：正交下是精确背面剔除，不必排序面。
3. `Z=exp(f)` + 焦点 `Fx=P[0]/(1-s)`：递归时子层天然对齐，且每层耗时相同。
4. `off=(k-5.5)*6*(1-m)`：一个乘子完成聚/散两态，没有中间乱线。
5. `sdBlock` 先 `q.y/=sq; q.xz*=sqrt(sq)` 再缩距离：压扁不穿地，SDF 仍近似 Lipschitz。
6. alpha 采样 + 同底图三层 blur：12000 粒子也有光晕+实心，成本极低。
7. 剪影画布一身三用（阴影/高光/遮罩）、先排 3000px 大板：桌面感强且省逐元素定位。
8. `boot(a,d)=outCubic(clamp((t-a)/d))` + 加法混合指数雾：HUD 有上电顺序，雾免费给景深。
9. 2D 画布当 G-buffer、GL 只做一遍全屏光照：真实感/代码量比最高。
10. 一份 SDF 距离同时出阴影/法线/AA/rim：一次求值四处复用。
11. 薄片用解析 slab + 2D SDF，不做 3D raymarch：成本降一个量级。
12. UI 先画进 overlay 再统一后处理采样：VHS/故障能连字一起扭。
13. 索引缓冲 + 统一 LUT + `dep` 门控：改色只换 ramp，光不会污染天空。
14. JS 只产元球列表、GPU 用 smin 融合：既可控又便宜。
15. 花字画到离屏 `lay` 再 `source-atop` 打高光：只作用在字上，不盖画面。
16. `spring()` 同时驱 translateZ 与 opacity、`(1-clamp(a))*-600`：未到位=在远处，一变量两用。
17. 页坐标固定、相机只改矩阵：标注永远跟着数据点，不漂。
18. 印章用 `destination-out` 在红块上刻白字：比画白字更像盖出来的。
19. `uFrame` 同喂 `boil` 与 `uFlick`：同一张画内完全静止，无插值穿帮。
20. 轮廓定义成归一化近失距离 `w=h.x/(t*px)`：阈值与分辨率、距离无关，推拉时线宽恒定。

## 7 已知缺陷与坑

- **注释漂移**：06 注释 "Seven thousand"、meta 写 7000，实际 `N=12000`；08 L241 恒 0 死代码；07 `drawSticker` L161–163 残留无效代码可删。
- **09 无 mb**：目录无 `render.args` → `--mb 1`（render.js L45 规定 frameKey 场景保持 1，要用 2 须 `--shutter 0`）。
- **vol2 去 3D 化**：11/13/15/16/17/18/20 纯 2D 或 DOM，19 是唯一 RM，14 仅借 `RM_COMMON`；`vol2/lib` 只有 core/gl/rm（与根 MD5 相同），没有 collage/glass/hud/pixel/retro/inkwash/variety。
- **vol2 工程分叉**：render.js 无断点续渲，`--still` 用 `split(':')`，绝对路径会被截断；synth.py 是裁剪版，删约 330 行 industry/卡通配乐（`mus_toon` 自根 L942）。
- **B 端 mb 普降**：17 组 24→4、16 组 8→3、01–05 十五片全 mb=2（03/04 由 6→2）；11 组 3→2、12 组 4→2、14 组 4→2、15 组 2→1。理由是改"信息落版"，不再靠连续形变。
- **库坑**：RM 要 `maxCoc>.5` 才开 DOF，aperture/maxCoc 会乘 `W/1216`，`uJit` 传 shader 时 y 取负，uniform 名写错静默；Post 浮点 target 依赖 `EXT_color_buffer_float`；glass 改 ns 要重编译 shader；pixel `flush` 前必须 `clear`，buf 存索引；clay 的 n 编进 `#define NOBJ`，超量静默丢；morph 逐粒 `drawImage` CPU 重、tinted 缓存 key 不含 soft；16 不预载 75 帧则首帧黑屏。
- **文案长度**：meta.js `desc` 34–57 字，超 ~60 字会压到底部进度条；`zh` 每行独立 72px 行。

## 8 改造入口

| 目标 | 第一步改哪里 | 行区/要点 |
|---|---|---|
| 改文案 | `comp/meta.js` + 各片 `C` 表 | vol2/11 `C` L13、vol2/17 `LAYERS` L14+`BODY` L18、vol2/20 `C` L12、vol2/07 L12–20、vol2/15 花字调用 L127–149 |
| 改节奏 | 片内 `EV`/节拍表 + 相机函数 | 11 L229–237 `plateAnim`、L238–251 `camera`；12b L18 `EV`、L27 `DIST`；vol2/03 L31–38 机关表；vol2/20 L41 `bike` 时间窗 |
| 做新风格 | 复制最小 `styles/NN` 目录 | 改 `index.html` 的 scene+render，再补 5 处：meta.js、balls.js 皮肤、`__cues`+300 帧、reel.html `HOOKF`、cover.html `P`；音频 `EXTRA['XX']`+SFX |
| 做行业片 | 复制 `industry/` 母风格 | 套 15s 结构（补 2–3s 动作段、钩子后移 6.8–9.0s），`examples.json` 定 mb，音频走 loudnorm，尾 2–4s 尾奏 |

改完任何 cue 必须 `node make.js cues NN` 重新 dump，否则音画错位。
