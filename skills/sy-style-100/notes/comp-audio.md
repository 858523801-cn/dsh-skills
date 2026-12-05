# comp 与 audio 技术笔记

仓库：`sy-style-100`。comp 四个文件、audio 三个文件已全读；`make.js` 是唯一调度入口。comp 被 make.js 引用的方式：`reel` 用 `render.js comp/reel.html --q ids=...`（L76）；`brand` 批量替换 `comp/reel.html`、`comp/meta.js`、`comp/cover.html` 的署名（L108）；`list` 用正则解析 `meta.js`（L87）。audio 侧 `reelplan.py` 也用正则读 meta.js 的 `id/dir`。

## A. comp 层

### 1. meta.js
`window.META` 是 20 条对象数组，是全仓唯一数据源。字段：
`id`（两位字符串）、`dir`（`styles/` 下目录名）、`zh`（标题数组，1–2 行，每行渲染成独立 72px 行并做遮罩上滑）、`en`（全大写，实测 8–21 字符）、`accent`（主色 hex）、`ball`（小球皮肤键）、`desc`（34–57 汉字，最长 57）、`tags`（固定 3 个，18px 药丸 + 7px 圆点）、`palette`（4–5 色，28px 圆点）、`bonus`（16–20 为 true，卡片显示「推荐 · 适合口播」徽标）。
版面约束（reel.html `.panel` 480×684，top 198）：数字 112px、标题 72px/86 行高、en 17px/字距 .32em、主色条 56×5、正文 24px/1.72/宽 470（约 19.5 字一行，desc 上限约 3 行）、标签一行 2–3 个、色板一行。故 desc 超 ~60 字会压到底部进度条。

### 2. balls.js
IIFE，导出 `window.drawBall(ctx, skin, R, t)`，`SKINS[skin] || SKINS.flat` 兜底。20 个皮肤键：sketch、iso、flat、line、candy、morph、sticker、hud、paper、glass、bauhaus、sun、pixel、liquid、variety、cursor、news、ink、clay、blueprint。
几何约定：坐标原点即球心，半径 R，只允许 `ctx.save/translate/rotate/clip`；动画一律由 `t` 驱动。工具：`h(n)` 为 `fract(sin(n*127.1+311.7)*43758.5453)` 哈希；`jag(ctx,r,n,amp,seed)` 生成 n 点带幅值抖动的锯齿圆（手绘/纸/黏土共用）；`shine()` 在 `(-0.35R,-0.42R)` 处打 0.6R 径向高光。
配色：主体色取自该条 `palette`/`accent`（如 flat 用 `#ff5a4e` + `#fdf0d5`），暗部靠径向渐变加深，反光统一白色低透明。
节奏：sketch/paper/clay 用 `Math.floor(t*12)%N` 做 12fps 定格抖动；morph/liquid 用 64 点、`sin(a*4+t*9)` 类形变；hud 用 `rotate(t*3)` 虚线环；pixel 以 `p=7` 网格逐格填色。

### 3. cover.html
1920×1080，`#m` 为 5×4 网格，`P` 表给每风格取一关键帧（`../frames/<id>/f00230.jpg` 形式），每格左上角 `data-n` 标号；`#shade` 径向压暗；标题 260px「20」+112px「种视频风格」+44px 副题 + 22px 署名。由 `make.js cover` 用 playwright 截图。

### 4. reel.html（片头/信息卡/转场/片尾）
常量：`INTRO=4, BLOCK=10, OUTRO=6, FPS=30`，`DUR=4+10N+6`；窗口 `WIN={w:1216,h:684,y:198,xL:80,xR:624}`；面板宽 480、左右交替（`sideOf(k)=k%2`，PANX L80/R1360）；`BR=46, FLOOR=990`，`RMAX=hypot(608,342)+6≈704`。
转场时序（相对落点 tau=0）：`TT={C0:-1.28, C1:-0.98, H1:-0.73, H2:-0.48}`；重力 `G=2*(990-540)/0.25²=14400`。小球先停在窗口中心 y=540，C1 起自由落体，H1/H2 两次触地反弹，H2 处切换皮肤与主色，tau=0 落到下一窗口中心；x 用 `inOutSine` 插值。伴随：6 层残影、速度挤压（`sx=1+sp/15000`）、落地冲击波（半径 `BR+230k`，0–0.55s）、12 颗 palette 粒子、地面接触椭圆尘环。
信息卡：每个元素带入场延迟 d —— 数字 .12、标题行 .22+i*.08（遮罩上移 90px）、en .36、色条 .42（宽 0→56）、正文 .5（clipPath 擦除 .7s）、标签 .72+i*.07（`outBack` 过冲 2.6）、色板标签 .9、色点 .95+i*.05、进度条 1.0；出场从 `8.5+PIN+(n-1-i)*.012` 开始，`PIN=.75` 让下一张提前 0.75s 滑入。
片头：0.3–1.75s 数字按风格关键帧闪切滚动 01→20，1.75 锁成「20」（punch `1+0.12e^(-9t)`），1.85–2.25 数字左移让位，2.0–2.45 标题上滑 150px，2.3–2.75 副题 64px，3.0–3.4 整体 blur 12px 上移 120px 退场；2.55 起 20 个色点 `spring(k300,c16)` 弹出，3.35 首个点缩成 7px 小球，g=6000 抛物线落到 4.0s 窗口中心，3.62 换皮肤。
片尾：20 个 44px 色号 chip，`0.1+i*.012` 弹入（outBack 1.3），间距 62，1.6s 起按 7Hz 各跳一次 14px；问题 0.35–0.85、副题 1.0–1.45、署名 1.8–2.6（字距 1.2→0.6em），末 0.8s 黑场。
窗口/背景：0–0.5s 圆形从 BR 撑到 RMAX，BLOCK-1.28→-0.98 收回到 BR；圆角 26，阴影预渲染（blur 110）。背景主色径向 tint（0.24/0.08 两档），落地后 1s 以 `2400*wipe` 半径圆形擦除换色；点阵透明度 .045、暗角 .45。

### 5. 新增一条片子要改 5 处
1) `meta.js` 追加对象（id/dir/zh/en/accent/ball/desc/tags/palette）。
2) `balls.js` 加皮肤（可复用已有的）。
3) `styles/<dir>/index.html` 暴露 `window.__cues`，并渲染 `frames/<id>` 300 帧（`--rs 0.633333` → 1216×684）。
4) `reel.html` 的 `HOOKF` 与 `cover.html` 的 `P` 各补一个关键帧号（缺省 200）。
5) `audio/synth.py` 的 `EXTRA['XX']=mus_XX`，新 cue 名补进 `SFX`；`reelplan.py` 自动从 meta.js 取目录，无需改。

## B. audio 层

### synth.py 架构
`SR=48000`，`BPM=120`（BEAT=.5，BAR=2.0），`rng` 固定 seed 7；全程单声道合成，`Mix.add` 用等功率声像 `cos/sin*1.414` 铺到 `drums/music/sfx/verb` 四总线，另有 `duck` 数组做侧链。基础件：`sine`、`polyblep_saw`（polyBLEP 抗锯齿）、`expenv`、`adsr(a,d,s,r,hold)`、butter `lp/hp/bp`、逐样本 `svf_lp/svf_bp`、`noise`。
`Mix.sidechain(t, depth=.55, rel=.18)`：`1-depth*exp(-n/SR/rel)` 与现有 duck 取 min，作用于 music 总线。
`render()` 两遍：第一遍每段独渲染 `drums*.9+music*duck*.85` 求 RMS，取中位数为 ref，`gain=clip(ref/lv,.5,2.8)`，intro 上限 1.0，避免各风格忽大忽小；第二遍正式混音并铺 cues/global_cues。混响为 1.8s、decay .55、12ms 预延迟的 IR，`fftconvolve` 后取 .5。总混 `drums*.9+music*.85+sfx*.9+verb*.5`，28Hz 高通，0.6s 淡出，RMS 归一到 .16，`tanh(x*1.2)/1.2` 软削，峰值压到 .84，再 `tp_limit(-2.4dBTP, 4×过采样, 5ms hold)`，写 int16 WAV。
响度标准：reel/style 不做 LUFS 归一，只保证真峰 < -1dBTP；industry 由 make.js 追加 `ffmpeg loudnorm=I=-15:TP=-1:LRA=11`、48kHz、AAC 256k。

### 音效全名单（91 个）
基础 27：whoosh、whoosh_up、riser_short、impact、impact_soft、ticks、pencil、click、ding、pop、scribble、boot、lock、beep、zoom、glitch、swell、glass、chime、sparkle、tail、suck、boing、boing2、land、expand、data。
EXTRA_SFX 37：block、blocks、sticker、pen、type、tick、paper、slap、drip、coin、thud、stamp、squish、tape、brush、blob、vhs、stretch、splash、snap、shutter、roll、powerup、levelup、jump、bonk、flag、fireworks、neon、morph、marker、laugh、guzheng、clink、clap、rim、sizzle。
卡通/行业 16：tip1、tip2、yawn、snore、slide_up、slide_down、lure、sniff、gulp、take、steamwhistle、zip、skid、harp_up、crash、wood。
动画环境 6：rainloop、step_soft、door_creak、birds、windchime、rope。
爵士 5：heart、knock、honk、check、vibe_up。

### 五个代表性合成法
- `kick`：正弦扫频 155→46Hz（时间常数 .035s）× 指数包络 .22s，叠 0.25×2.5kHz 高通噪声 click（4ms），`tanh(drive 1.4)` 归一。
- `bell`：FM，载波 f、调制比 3.5、指数 `3.2*bright*e^(-t/.35)`，主包络 .7s，加 2f 泛音（.3s），2ms 起音。
- `whoosh`：噪声过 `svf_bp`，截止按 300→6000Hz 指数扫 0.55s，包络 `t^1.5*e^(-((t-.85)²/.05))`。
- `riser`：带通噪声 `200*40^t`，包络 `t²*.7`；叠正弦 `200*8^t`，`t³*.18`。
- `clap`：0/11/22ms 三段噪声，900–4000Hz 带通，前两段 8ms、末段 120ms 衰减。
（另：`sparkle` 为 E7/B7/G#7/E8 四枚 bell 间隔 60ms、增益 .12。）

### mus_XX 共同结构
签名统一 `(M, tb, name, root, tones, bi)`。`section_music` 按 BAR 循环，`bars=round(dur/2)`、起点 `b0=round(t0/2)`，和弦取 `PROG[(b0+bi)%4]`（Am→A2/A3C4E4、F、C、G，循环）；`chord_ext` 补七音：C/F 加 11 半音，其余加 10。分层固定为 drums（kick/clap/snap/hat/shaker/rim/cowbell/taiko）+ bass（sub/bass_saw/tri_bass/upright/tuba）+ harmony（pad/strings，三重 detune ±0.012）+ lead（marimba/bell/piano/chip/ks/toy/xylo/glide）；凡四踩 kick 必配 `M.sidechain(tb+q*BEAT, .35–.7)`。`bi` 奇偶做变奏（mus_15 第 2 小节加鼓花，mus_18 奇偶切 flute，mus_13 换旋律表）。
归属：01/08/10 内联写在 `section_music`；02–07、09、11–20 走 `EXTRA`；industry 另有 toon、toon_end、anime、anime_rain、anime_night、jazz、jazz_end。

### dumpcues.js
playwright 启 chromium（swiftshader），viewport 480×270，访问 `index.html?render=1&rs=0.25&nolabel`，`waitForFunction(window.__cues 为数组)`，浅拷贝后写 `styles/<dir>/cues.json`（保留 t/sfx/gain/pan）。这样 `T0 + x/SPEED` 之类表达式已被求值。

### reelplan.py
`INTRO 4 / BLOCK 10 / OUTRO 6`。片头固定 6 cue（riser_short .05、ticks .3、impact 1.75、whoosh 3.0、pop 3.35、sparkle 3.62 gain .5）；每风格段读 `cues.json`（缺失则正则抓 `index.html` 的 cues 数组）；片尾固定 4 cue。`global_cues` 在每个边界 B：`B` 处 land .9 + expand .7；`k>0` 时 `B-1.28` suck .8、`B-.73` boing .8、`B-.48` boing2 .8 + sparkle .35，与转场时序一一对齐。

## C. 给新风格配音检查清单
1. `meta.js` 的 `id` 与 `dir` 必须写成 `id: 'XX', dir: '...'` 的相邻顺序（reelplan 正则依赖）。
2. 跑 `node make.js cues XX` 生成 `cues.json`；逐个核对 sfx 名都在 `SFX` 中。
3. 新音效：定义 `def sfx_x()` 后 `SFX.update({...})`，避免覆盖同名旧键。
4. 新配乐：写 `mus_XX(M, tb, name, root, tones, bi)` 并注册 `EXTRA['XX']`；只排 2s 一小节、120BPM，切点落在边界。
5. 电平不用手调，交给 `render()` 两遍自动 gain；intro 会被压到 ≤1。
6. 四踩 kick 必须 `M.sidechain(tb+q*BEAT, .4–.7)`，否则低频糊。
7. 声像控制在 ±0.4、混响 send 0.2–0.6，别全挤中间。
8. 先 `python audio/synth.py plan.json x.wav` 试听，确认没有 `missing sfx` / `no music for`，并看 limiter 打印的衰减量。
9. 成片走 industry 分支时用 `loudnorm I=-15`；reel/style 分支只保证真峰。
10. 改完 cue 名务必重新 dump，再走 reel，否则音画错位。
