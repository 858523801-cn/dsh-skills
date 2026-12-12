# sy-style-100 · 通读清单（风格索引 + 可复用技法）

> 仓库作者：肖雄 XIAOXIONG · MIT。本机安装位置：`C:\Users\85852\.trae-cn\skills\sy-style-100`
> 本文基于源码通读整理，行号均指该安装路径下的文件。

---

## 一、运行契约（lib/core.js）

所有场景都是同一个骨架：

```js
const stage = Reel.makeStage('#背景色');
const C = Reel.cfg({ title: '可被 ?cfg= 覆盖的文字' });
Reel.scene({
  duration: 10, fps: 30,
  fonts: ['900 100px "Noto Sans CJK SC"'],   // 先加载再渲染
  setup() { /* 只做一次：纹理、离屏画布、图片 */ },
  frameKey: (t) => Math.floor(t * 12),       // 可选：一拍二定格
  cues: [{ t: 0.62, sfx: 'splash', gain: 0.8 }],
  render(t) { /* 只依赖 t，必须是纯函数 */ },
});
```

必须记住的 API（core.js:167）：

| API | 作用 |
|---|---|
| `Reel.W/H` = 1920×1080 | 设计坐标；渲染时整页按 `Reel.RS` 缩放 |
| `Reel.canvas2d(parent,{w,h,x,y,scale})` | 后备缓冲跟着 RS 走，每帧调 `begin()` 重置变换 |
| `Reel.E` | 20 条缓动（in/out/quad…quint、expo、back、sine） |
| `Reel.spring(t,{k,c,m,v0})` | 闭式阻尼弹簧，0→1，确定性 |
| `Reel.rng(seed)/hash/noise1/noise2` | 确定性随机与噪声 |
| `Reel.step(t, fps)` | 定格到某一帧率（一拍二/一拍三） |
| `Reel.win(t,a,d,ease)` | 区间内的进度，做「第几秒发生什么」 |
| `Reel.drawOn(path,p)` | `strokeDashoffset` 描线 |
| `Reel.cfg(defaults)` | 画面文案统一入口，`?cfg=` 可覆盖 |
| `Reel.ownJitter` | 场景自己在 shader 里抖动时置 true |
| `window.__seek(t)` | 渲染器调用；内部 await 字体与 setup |

三条硬规则：**render(t) 不能依赖上一帧**；**随机必须带种子**；**设计坐标永远按 1920×1080 写**。

---

## 二、工具库（lib/，19 个文件）

| 文件 | 能力 | 关键导出 |
|---|---|---|
| `gl.js` | 极简 WebGL2：全屏三角形、编译着色器、uniform、纹理/FBO；`Post` 做 bloom+色差+扫描线+颗粒+暗角 | `Reel.GL`、`Reel.Post` |
| `rm.js` | 光线步进框架：HDR 场景 → bloom → 电影色调映射 + 调色 + 颗粒；预置噪声/SDF/smin/相机/ACES；可选 DOF、多级模糊、bands | `Reel.RM(stage,{scene,bloom,expo,...})` → `{render,set,setArr}` |
| `toon.js` | 经典剧场动画：粗细变化的墨线、赛璐珞阴影月牙、锥形笔触、眼/嘴/肢体、水粉背景、胶片抖动与颗粒 | `Toon.*`（约 243 行处挂载） |
| `morph.js` | 粒子形变：从 2D 图形采样点并沿深度挤出；带 3D 相机、深度、模糊、辉光的粒子帧 | `MK.sample`、`MK.frame` |
| `sticker.js` | 乙烯基贴纸：模切白边、剪影（阴影/高光共用）、拍下动画、翘角挤压、反光扫过 | `ST.make`、`ST.draw` |
| `hud.js` | 点云 + 飞行 HUD：投影、加色点绘、线/文字/角标/框、故障与扫描线后处理 | `HUD.cloud/cam/proj/points/post` |
| `collage.js` | 09 拼贴引擎：albedo/props/lift 三缓冲 + 高度场打光（区域光接触阴影、AO、纸纹、窗光反射、黄金时刻遮光） | `CL.init` + `makePiece` |
| `collage-parts.js` | 可复用实体纸件：赎金字块、标签、拍立得、胶带、印章等 | `CP.*` |
| `glass.js` | 液态玻璃：SDF 圆角倒角、折射透镜、RGB 分离、磨砂、边缘高光、软阴影、smooth union 融合/分裂 | `GLS.init` → `draw(t,shapes,orb)` |
| `plates.js` | 包豪斯薄板：解析求交（ray/slab + 面内 2D SDF）、胶合板边、区域光软阴影、柔光箱反光、cyc 影棚 | `PLATES.make` |
| `retro.js` | 合成波 + VHS：地形谷、铬金字、霓虹字、棕榈、OSD；VHS pass（色度溢出、tracking band、head-switch、扫描线） | `RETRO.init` → `valley/finish` |
| `pixel.js` | 索引色像素：色阶、Bayer 抖动、put/rect/line/circ、5×7 西文字库、12/16px CJK 栅格化、字符地图精灵、自动描边、×4 放大 | `PX.init` |
| `chrome.js` | 液态金属棚拍：暗场柔光箱、冷/品红条灯、正面补光、可移动扫光、镜面互反射、黑亮地面与接触阴影 | `CHROME.make` |
| `variety.js` | 综艺花字：多层描边渐变字 + 立体挤出、贴纸、爆炸线、火花、滚动字幕、popIn/popOut、推镜 | `VAR.init` |
| `inkwash.js` | 水墨：向密度画布叠加 R=墨/G=淡墨/B=朱砂；shader 转成洇边、积墨、干笔、宣纸纤维；笔触/皴/印章/手卷相机 | `INK.init` |
| `clay.js` | 黏土定格：物体列表（11 种几何）、同组融化、指纹、squash、下落回弹；光线包围盒加速 | `CLAY.make/quat/hex/drop` |
| `blueprint.js` | 蓝图：由 raymarcher 自己找轮廓（近失）与折线（法线跳变）、剖面线、绘图机揭示、扫描线转实物、标注叠层 | `BP.make`、`BP.overlay` |

依赖关系：`core.js` ← 所有；`gl.js` ← `rm.js`/`collage.js`/`glass.js`/`retro.js`；`rm.js` ← `plates/chrome/clay/blueprint` 及 05/11/14/15/19/20 场景。

---

## 三、20 种风格索引（第一期 styles/）

| # | 风格 | 管线 | 画布 / --mb | 关键节拍（音效卡点） | 核心手法 | 可复用点 |
|---|---|---|---|---|---|---|
| 01 | 逐帧手绘 | WebGL2 光线步进 G-buffer → 风格化 pass → 2D 手绘叠加 | 设计 1216×684 / 无 mb（12 张每秒） | pencil 0.2 → scribble 1.3 → swell 2.6 → whoosh 4.75 | 蓝铅笔起稿、石墨线、水彩晕染、阴影罩染排线；边缘「沸腾」抖动；纸纹颗粒 | **同一 3D 世界每帧重画成画**：G-buffer 出法线/深度后做手绘化，而不是画贴图 |
| 02 | 等轴 2.5D | 2D canvas 正交盒体渲染 | 1920×1080 / 3 | whoosh 0.35 → blocks 1.0/1.6/2.2 → swell 5.2 → chime 6.4 | 道路自绘、建筑从中心成波弹起、车窗灯逐个亮、日落换光、镜头缓慢环绕 | 等轴投影 + `shadeFace` 三面明暗，用 2D 得到可环绕的 3D 感 |
| 03 | 扁平矢量 | 2D canvas 矢量 | 1920×1080 / 6 | pop 1.5/3.1/4.9/6.4 → impact_soft 7.55 → sparkle 7.7 | 四层嵌套插画无缝闭环；`par(p,fn)` 按层做视差缩放 | **无限缩放闭环结构**：每次穿越用同一套画法，结尾回到开头 |
| 04 | 线条动画 | 2D canvas，自写 Perlin noise3 | 1920×1080 / 6 | swell 0.2 → whoosh 2.6 → chime 4.4 → pen 5.6 → sparkle 7.4 | 900 根发丝金线按噪声流动，再排序成透视山脊；镜头前滑、日出、一条亮线走到最远山顶 | 大量细线用「噪声流场 → 目标脊线插值」做形态转换 |
| 05 | 3D 渲染 | Reel.RM 光线步进 | 全屏 / 2 | thud 0.82/1.57/2.42 → roll 2.55 → clink 3.4 | 粉彩棚拍：糖块落成领奖台、金环欧拉盘、玻璃珠、铬球登顶；区域光软阴影、AO、清漆、玻璃焦散、景深 | **材质叙事**：同一条时间轴只靠「物体落定」制造节奏 |
| 06 | 形变动画 | 2D canvas 加色发光合成 | 1920×1080 / 6 | 变形 0.55/2.0/3.45/4.9/6.35 → impact 6.95 | 12000 点从离屏画布采样成形；curl-noise 风涡、从左到右错峰、spring 落定；镜头环绕 | `samplePoints` 任意 2D 图形 → 3D 点云，是「文字/图标变成粒子」的通用解 |
| 07 | 贴纸科普 | 2D canvas 贴纸工厂 | 板 3560×1700 / 8 | sticker 1.05/1.3/2.05/2.3 → marker 1.95 | 模切白边、落地阴影收紧、翘角、倾斜时反光扫过；马克笔箭头；镜头像老师的手巡游 | 白边剪影一次生成，阴影/高光/边线共用同一 mask |
| 08 | 赛博 HUD | 2D canvas 加色点云 + 后处理 | 1920×1080 / 6 | boot 0.1 → beep 3.4/4.4/5.4 → lock 6.3 → glitch 7.7 | 约 5 万点 LiDAR 城市、扫描波点亮、全套飞行 HUD、准星捕获锁定飞车；故障切片、RGB 分离 | HUD 的「仪表语法」：罗盘/速度带/雷达用同一投影函数驱动 |
| 09 | 拼贴剪贴 | WebGL 高度场打光（albedo+props+lift 三图） | 1920×1080 / 无 mb（定格 12fps） | paper/slap 从 0.2 起密集卡点 | 撕纸白纤维、网点印刷、拍立得、泡棉垫高的赎金字、Dymo 压纹、胶带、橡皮章；窗光带树影移过桌面 | **把平面元素当有厚度的实体**：高度图 → 软阴影/AO/掠射纸纹，一次性换取真实感 |
| 10 | 玻璃拟态 | 2D 壁纸 → WebGL SDF 玻璃 | 1920×1080 / 2 | blob 0.3/2.55/7.45 → expand 1.5 → stretch 3.25/4.25 | 极光弥散壁纸；玻璃形状 = 圆角倒角 SDF，边缘透镜、中心微放大、RGB 分离、磨砂、边缘光；smooth union 融合 | SDF 融合 + 折射：形状变化天然带「液体」过渡 |
| 11 | 包豪斯 | Reel.RM + plates 解析求交 | 全屏 / 3 | block 每 0.5s 一拍（120 BPM）→ 6.5s 对齐 | 20 块胶合板悬空，侧面看是雕塑，唯一视角拼成海报；薄板解析求交、胶合板边、柔光箱、对齐瞬间收景深 | **错觉对齐**：先定最终屏幕构图的 uv，再反推每块板的空间位置 |
| 12 | Synthwave | WebGL 光线步进地形 + 2D 叠加 → VHS pass | 1920×1080 / 4 | vhs 0.2 → whoosh 2.0 → impact 5.55 → neon 5.6 | 发光网格高度场、条纹落日、棕榈；铬金大字与霓虹手写；色度溢出、tracking band、head-switch、扫描线 | 后处理当「时代滤镜」：VHS pass 一行参数就把画面拉回 80 年代 |
| 13 | 像素风 | 低分辨率索引色缓冲 ×4 放大 | 304×171 逻辑 / 无 mb | jump/coin 固定卡点 | 11 组色阶、Bayer 抖动天空、视差层、色彩循环瀑布、提灯按抖动写入世界、开门通关 | **小画布 + 索引色**：所有细节在 304×171 内解决，放大不糊 |
| 14 | 液态流动 | Reel.RM | 全屏 / 4 | drip 0.8 → splash 0.84 → 连续 drip 2.24–2.97 | 单镜到底微距：滴落、皇冠水花、表面张力融合、聚柱、凝成播放键、卫星回绕、光扫 | 18 个元球的 uniform 数组 + 形态插值，做「一镜到底的物体生长」 |
| 15 | 综艺花字 | Reel.RM 拍「素材」+ 2D 花字层 | 全屏 / 2 | splash 0.6 → impact 0.66 → sizzle 2.6 → sticker 5.0 | 铸铁锅煎蛋（蛋白铺开、边缘焦脆、戳破流心）；多层描边渐变字、拟声字、模切表情、爆炸线、卡点推镜、闪白 | 「假素材 + 真花字」：底片拍得越实，花字越好笑 |
| 16 | 真实页面 2.5D | DOM + CSS 3D | 1920×1080 / 8 | whoosh 0.2 → swell 1.4 → click 3.75 → pop 4.1/4.4/4.7 | 剪辑软件拆成 `preserve-3d` 悬浮面板；景深在层间切换；光标点「AI 一键成片」、素材飞上时间线 | 用 DOM 排版做 UI，天然获得真实字体与间距 |
| 17 | 数据新闻 | 2D canvas 一次性排版 1600×2600 | 1920×1080 / 24 | paper 0.3 → marker 1.0 → pop 2.9 → ticks 4.8 → stamp 6.6 | 真实报纸版式（报头/衬线标题/双栏/图注）；折线图生长、数字滚动、华夫图、荧光笔；镜头按阅读视线游走 | **排版驱动运镜**：先排好整版，再用相机在版面上「读」 |
| 18 | 水墨国风 | 单 fragment shader + 2D 书法印章 | 1920×1080 / 2 | pop 0.42/0.5 → whoosh 2.0 → scribble 5.7 → impact 8.15 | 墨滴扩散成远山、皴法、干笔、宣纸纤维；每层山是独立深度平面，推镜时雾山分开；题诗与朱印 | 用「密度画布 + 材质 shader」分离控制与质感，改画不改 shader |
| 19 | 黏土定格 | Reel.RM，12fps | 全屏 / 2 + `--shutter 0` | land 0.47/0.87/1.22 → suck 1.5 → boing 2.4 | 三团彩泥揉合出大理石纹 → 知更鸟；每张重做指纹与疙瘩（boil）、曝光闪烁、微距散景 | 「不完美」是可信度来源：boil + 指纹 + 曝光闪烁三件事 |
| 20 | 蓝图工程图 | Reel.RM + BP 叠层 | 全屏 / 2 | pen 0.4 → tick 1.7/2.1/2.5 → whoosh 3.9 → clink 4.95 | 麦克风爆炸图：轮廓由近失光线找、折线由法线跳变找；尺寸线跟随零件；组装后扫描线转实物 | **自动描线**：不改模型，只在 shader 里检测「近失 + 法线跳变」 |

第二期 `vol2/styles/` 是同一套 20 种技术、全部换题材（夏日烟火、微型塔、连锁反应、谐波图、琥珀、轨道锁定、咖啡之旅、玻璃卡、节拍、喷气飞跃、日落快车、大理石倾倒、压哨球、产品页、奶茶经济、墨竹、黏土火箭、蓝图自行车）。改法完全一样，进 `vol2` 目录跑同样命令。

---

## 四、可复用技法清单（跨风格提炼）

**时间轴**
1. 一切从 `t` 计算，函数内不存状态；要「上一帧」的地方用解析式（弹簧闭式解）。
2. 用 `Reel.win(t, 起始, 时长, ease)` 写「第几秒发生什么」，不要写 if 链。
3. 拍点对齐：`B = 0.5`（120 BPM），所有撞击、变形、切换落在 0.5 的整数倍。
4. 每条视频只留 **一个钩子时刻**（对齐、锁定、爆炸、盖章），前后都在为它蓄力。

**质感**
5. 平面元素要「实体化」：高度图/厚度/光泽/纸纹 → 一次光照换真实感（09、07、13）。
6. 可信度来自瑕疵：boil 抖动、指纹、曝光闪烁、纸纤维、镜头色散（01、19、09）。
7. 材质即叙事：玻璃折射、金属反射、黏土次表面——观众看的是材质变化（05、14、19）。

**镜头**
8. 一镜到底比剪辑更抓人：用一个连续参数驱动缩放/推进/环绕（03、14、18）。
9. 景深当标点：在对齐/落定瞬间收光圈（11），在微距时放散景（19）。
10. 排版驱动运镜：先排整版，再让相机像眼睛一样读（17、16）。

**合成**
11. 分层：2D 背景 → GL 前景 → 后处理（bloom / 色差 / 扫描线 / 颗粒 / 暗角）——`Reel.Post` 已封装。
12. 运动模糊靠子帧：`--mb 2` 普通、`--mb 6` 快速运镜、`--mb 12–24` 甩镜；定格配 `--shutter 0`。
13. 文字永远最后画：先构图、再打光、最后叠字，避免被后处理糊掉。

**音频**
14. 音效时间戳与画面共用同一组数字（`cues` 与 `render(t)` 里的阈值同一来源），改节奏只改一处。

---

## 五、音频系统（audio/synth.py）

- 纯 numpy/scipy 合成，无采样素材；44.1k 立体声，按 `cues` 逐点贴音效。
- 音效分两层字典：`SFX`（基础 25 个）与 `EXTRA_SFX`（约 37 个）。
- 基础：`whoosh / whoosh_up / riser_short / impact / impact_soft / ticks / pencil / click / ding / pop / scribble / boot / lock / beep / zoom / glitch / swell / glass / chime / sparkle / tail / suck / boing / boing2 / land / expand / data`
- 扩展：`block / blocks / sticker / pen / type / tick / paper / slap / drip / coin / thud / stamp / squish / tape / brush / blob / vhs / stretch / splash / snap / shutter / roll / powerup / levelup / jump / bonk / flag / fireworks / neon / morph / marker / laugh / guzheng / clink / clap / rim / sizzle`
- 每种风格有专属「音色世界」函数 `mus_01 … mus_20`（例如 02 卡林巴 + 软鼓、03 弹跳流行、13 芯片音）；和弦进行固定 Am–F–C–G，带 sidechain ducking。
- 出片后统一 `loudnorm=I=-15:TP=-1:LRA=11`，48k / AAC 256k。

---

## 六、60 条行业广告片（industry/）

每种风格 3 个行业，15 秒，品牌虚构、可直接改成自己的：

| 期 | 风格 | 行业（编号 → 行业/品牌） |
|---|---|---|
| 1 | 01 逐帧手绘 | 01a 咖啡烘焙/巷口咖啡 · 01b 民宿/云栖小院 · 01c 婚礼/拾柒婚礼 |
| 1 | 02 等轴 | 02a 工厂数字化/恒创精工 · 02b 园区招商/青禾产业园 · 02c 供应链SaaS/货流通 |
| 1 | 03 扁平 | 03a 教育培训/小步数学 · 03b 企业内训/新人七日通 · 03c App/每日小账 |
| 1 | 04 线条 | 04a 建筑/白石建筑 · 04b 律所/衡正律所 · 04c 腕表/ORIN |
| 1 | 05 3D | 05a 软糖/果汁软糖 · 05b 口红/绯FEI · 05c 榨汁杯/随鲜 |
| 2 | 06 形变 | 06a 健身/燃点 · 06b 耳机/声屿 · 06c 课程/一人公司训练营 |
| 2 | 07 贴纸 | 07a 家政/小蜜蜂 · 07b 宠物医院/毛孩子 · 07c 生鲜/邻里鲜 |
| 2 | 08 HUD | 08a 无人机测绘/云眸 · 08b 安防/守望 · 08c 电竞馆/零点 |
| 2 | 09 拼贴 | 09a 书店/慢读书屋 · 09b 旅行/出逃 · 09c 私房菜/阿婆 |
| 2 | 10 玻璃 | 10a 美业/约美 · 10b 智能家居/栖家 · 10c 电台/夜航 |
| 3 | 11 包豪斯 | 11a 设计工作室/方寸 · 11b 家居/几何物 · 11c 画廊/白盒子 |
| 3 | 12 Synthwave | 12a Livehouse/午夜磁带 · 12b 洗车/霓虹车坊 · 12c 电玩城/星际 |
| 3 | 13 像素 | 13a 游戏工作室/八位元 · 13b 少儿编程/小码星球 · 13c 奶茶/茶小满 |
| 3 | 14 液态金属 | 14a 珠宝/素银 · 14b 精华/澄露 · 14c 精酿/铁锚 |
| 3 | 15 花字 | 15a 探店/火候小炒 · 15b 直播带货/橙心果园 · 15c 驾校/安心 |
| 4 | 16 页面 2.5D | 16a SaaS/客满云 · 16b 电商详情/轻野 · 16c 招聘/好职通 |
| 4 | 17 数据新闻 | 17a 财税/明账 · 17b 体检/安康 · 17c 门店数据/小店参谋 |
| 4 | 18 水墨 | 18a 茶庄/云岫 · 18b 中医馆/仁和堂 · 18c 古镇/青溪 |
| 4 | 19 黏土 | 19a 手工坊/小泥巴 · 19b 蛋糕/糖果屋 · 19c 宠物用品/毛球 |
| 4 | 20 蓝图 | 20a 全屋定制/木作家 · 20b 工业零件/精工机械 · 20c 智能锁/安心 |

---

## 七、二次创作流程

1. **只换文案**：改文件顶部 `Reel.cfg({...})`；信息卡改 `comp/meta.js`。
2. **换署名**：`node make.js brand 中文名 ENGLISH`。
3. **改节奏**：先调 `cues` 与 `render(t)` 里的时间常量（它们应共享同一个变量），再重跑 `node make.js cues`。
4. **照着做新风格**：复制同管线的 `styles/NN-*/index.html` 当骨架 → 改 `setup` 里造素材 → 用 `win/spring/E` 重写时间轴 → 在 `comp/meta.js` 加条目、`comp/balls.js` 选球皮肤 → `render.args` 定 `--mb`。
5. **自查**：`still` 看开头/钩子/结尾三帧；出片后抽 6–9 帧拼联系表；检查运镜处有无双重影（子帧不够）与画布边缘穿帮；响度 `-15 LUFS / TP ≤ -1 dBTP`。

## 八、本机环境备忘

- 依赖：Node 26、Playwright Chromium、FFmpeg 9.1（`.tools\ffmpeg`，含 libx264）、项目 `.venv` 的 Python 3.14 + numpy/scipy、Noto Sans/Serif CJK SC + Inter 字体（均用户级安装）。
- 已修 Windows bug：`render.js:37` 单帧参数 `--still t:path` 按首个冒号切分，否则盘符 `C:` 会被截断，输出写成名为 `C` 的乱文件。
- 命令需在新终端运行（PATH 已写入用户环境）；纯 CPU 渲染：2D 风格 1–10 分钟/条，WebGL 5–40 分钟，3D 25–80 分钟；有独显可加 `--hwgpu`。
