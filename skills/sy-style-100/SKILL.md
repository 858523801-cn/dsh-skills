---
name: sy-style-100
description: 用纯代码（Canvas / WebGL / 光线步进 3D）做商用水准的视频。仓库里有 100 条可直接渲染、可改的视频：20 种风格第一期、第二期各 20 条，加 60 条中小企业行业广告片。写确定性的 HTML 场景、逐帧渲染、运动模糊、合成信息卡与转场、程序化配乐音效。在本仓库里改风格、出片、做行业广告片或新做风格时使用。
---

# 纯代码视频（sy-style-100）

用户通常会让你：改某个风格的文字/颜色/节奏、渲染出片、照着已有风格新做一个风格、或做一条 15 秒行业广告片。每个风格是一个 HTML 场景，渲染器按时间逐帧截图，再合成视频、配上程序合成的音效。

- `styles/`：第一期，20 种风格各一条（10 秒）
- `vol2/`：第二期，20 种风格、题材全换；进入 `vol2` 文件夹跑同样命令
- `industry/`：60 条 15 秒行业广告片（每风格 3 个行业）
- `lib/`：core + 19 个工具库；`comp/`：片头/信息卡/转场/片尾；`audio/`：合成配乐
- `KNOWLEDGE.md`：**先看这个**。全仓库精读后压成的一页速查：12 条管线能力矩阵、20 风格不可省的特征（带数值）、时间轴模板、声音参数、20 个可搬运技巧、已知缺陷、改造入口
- `notes/`：12 份逐文件精读笔记（lib、comp+audio、styles 四组、vol2 两组、industry 四组）
- `REFERENCE.md`：早期整理的 20 风格索引、库表、音效名单、60 条行业对应表

> 已通读（2026-12-04）：20+20 个场景、60 条行业片、18 个 lib、comp/audio 全部、`make.js`/`render.js`、vol2 的调度与信息卡。除二进制素材与自动生成的 `cues.json` 外，源码已全部读过。

> **DSH 安装说明（2026-12-05）**：本技能目录只放文档快照（`SKILL.md`、`KNOWLEDGE.md`、`REFERENCE.md`、`notes/`），可以直接按相对路径读；**可运行的仓库本体**（`styles/`、`vol2/`、`industry/`、`lib/`、`comp/`、`audio/`、`out/`、`.tools`、`.venv`、`node_modules`）在 `C:\Users\85852\.trae-cn\skills\sy-style-100`。下面所有出片命令都用 `$S` 指向该路径，不要在技能目录里执行。仓库更新后，把 `KNOWLEDGE.md`/`REFERENCE.md`/`notes/` 重新复制过来即可。

## 〇、运行方式（与当前项目无关）

安装位置固定为 `~/.trae-cn/skills/sy-style-100`（Windows 即 `C:\Users\<用户名>\.trae-cn\skills\sy-style-100`）。这是**用户级 skill，任何项目、任何会话都能调用**，命令不依赖当前工作目录：

```powershell
$S = "$env:USERPROFILE\.trae-cn\skills\sy-style-100"
node "$S\make.js" still 09 6.5          # 单帧检查
node "$S\make.js" style 09              # 出片 → $S\out\09.mp4
```

若 shell 里 `ffmpeg` / `python` / `node` 找不到，先补环境（只影响当前会话）：

```powershell
$env:Path = "$S\.tools\ffmpeg;$S\.venv\Scripts;C:\Users\$env:USERNAME\.trae-cn\binaries\node\versions\26.13.0;" + $env:Path
```

本机已就绪：Node 26 + Playwright Chromium + `node_modules`、FFmpeg 9.1（`.tools\ffmpeg`，含 libx264）、skill 内 Python venv（`.venv`，numpy/scipy）、Noto Sans/Serif CJK SC + Inter 字体。**不要重复安装**。

换机器或依赖缺失时按这个顺序补：`npm install` → `npx playwright install chromium` → `python -m venv .venv && .venv\Scripts\pip install -r requirements.txt` → 下载 FFmpeg essentials 到 `.tools\ffmpeg` → 安装 Noto CJK SC / Inter 字体。缺字体时中文会变成方块，`still` 一看就知道。

其他注意：新装字体后 Chromium 要重启进程才认；纯 CPU（SwiftShader）耗时 2D 1–10 分钟/条、WebGL 5–40 分钟、3D 光线步进 25–80 分钟，有独显加 `--hwgpu`；Windows 上 `render.js` 的单帧参数须按**第一个冒号**切分（已修，否则盘符 `C:` 被截断，输出写成名为 `C` 的乱文件）。

## 一、质量标准（最重要）

目标是画面像真实拍摄或顶级工作室作品，**看不出是代码做的**。不要做"一看就是电脑画的"平面图层。

新做或改一个风格前，先想清楚"这种风格在真实世界里是什么"，再按那个物理世界去造：

- 拼贴 = 桌上的纸：厚度、撕边的白色纤维、泡棉垫高的字、胶带、印章油墨、窗光和阴影（`styles/09-collage`：颜色/高度/光泽/纸纹画进几张画布，再用 WebGL 打光）
- 黏土 = 手捏的泥：指纹、微微抖动、微距景深、12 张/秒定格（`styles/19-clay`）
- 包豪斯 = 一组只在一个角度才拼成海报的悬浮胶合板（`styles/11-bauhaus`：射线与薄板解析求交）
- 水墨 = 宣纸上墨晕成山、一笔笔画出、最后盖朱印（`styles/18-ink`）

真实感来自：面积光软阴影、环境光遮蔽、材质（纸纹、清漆、金属、玻璃折射）、景深、运动模糊、镜头感（暗角、轻微色散、颗粒、曝光闪烁）、随时间变化的光线。每个 10 秒场景要有**一个钩子时刻**和清晰节拍（120 BPM，一拍 0.5 秒）。

## 二、场景契约

```js
const stage = Reel.makeStage('#背景色');
const C = Reel.cfg({ title: '可替换的文字' });   // 画面文字都放这里，?cfg= 可覆盖
Reel.scene({
  duration: 10, fps: 30,
  fonts: ['900 100px "Noto Sans CJK SC"'],
  async setup() { /* 一次性准备：纹理、离屏画布、图片 */ },
  frameKey: (t) => Math.floor(t * 12),           // 可选：定格动画（12 张/秒）
  cues: [{ t: 0.62, sfx: 'splash', gain: 0.8 }], // 音效名见 audio/synth.py 的 SFX / EXTRA_SFX
  render(t) { /* 只根据 t 画这一帧 */ },
});
```

硬性规则：

- `render(t)` 必须确定性：同一个 t 永远同一张图；随机用 `Reel.rng(seed)`，不用 `Math.random()` 驱动动画。
- 设计坐标 1920×1080；整页按 `Reel.RS` 缩放，画布分辨率要乘 RS。
- `render.args` 写渲染参数：普通 `--mb 2`、快速运镜 `--mb 12–24`、定格 `--mb 2 --shutter 0`。
- 新风格要同步 `comp/meta.js`（中文介绍 ≤57 字、3 个标签、4–5 个配色）和 `comp/balls.js`（小球皮肤）。

## 三、20 种风格速查

| # | 风格 | 管线 | 代表作法 |
|---|---|---|---|
| 01 | 逐帧手绘 | 光线步进 G-buffer → 手绘化 pass → 2D 叠加 | 3D 世界每帧重画成铅笔/水彩 |
| 02 | 等轴 2.5D | 2D canvas 正交盒体 | 三面明暗 + 环绕镜头 |
| 03 | 扁平矢量 | 2D canvas | 四层嵌套无缝缩放闭环 |
| 04 | 线条动画 | 2D canvas | 900 根噪声流线排序成山脊 |
| 05 | 3D 棚拍 | Reel.RM | 区域光软阴影 / 清漆 / 焦散 |
| 06 | 粒子形变 | 2D 加色发光 | 图形采样成 3D 点云 + curl-noise |
| 07 | 贴纸科普 | 2D canvas | 模切白边 + 落地挤压 |
| 08 | 赛博 HUD | 点云 + 后处理 | LiDAR 扫描波 + 锁定 |
| 09 | 拼贴剪贴 | WebGL 高度场打光 | 纸件当实体：软阴影/AO/纸纹 |
| 10 | 玻璃拟态 | 2D 壁纸 → WebGL SDF | 折射透镜 + RGB 分离 + 融合 |
| 11 | 包豪斯 | RM + 薄板解析求交 | 唯一视角拼成海报 |
| 12 | Synthwave | 光线步进地形 → VHS pass | 色度溢出 / tracking band |
| 13 | 像素风 | 304×171 索引色 ×4 | Bayer 抖动 + 色彩循环 |
| 14 | 液态金属 | Reel.RM | 元球阵列一镜到底生长 |
| 15 | 综艺花字 | RM 拍素材 + 2D 花字 | 多层描边立体字 + 拟声字 |
| 16 | 页面 2.5D | DOM + CSS 3D | preserve-3d 面板 + 景深切换 |
| 17 | 数据新闻 | 2D 排版 1600×2600 | 排版驱动运镜 |
| 18 | 水墨 | 单 shader + 2D 印章 | 墨密度/洇边/皴法/宣纸纤维 |
| 19 | 黏土定格 | Reel.RM 12fps | 指纹 + boil + 曝光闪烁 |
| 20 | 蓝图 | RM + 叠层 | 近失线找轮廓、法线跳变找折线 |

跨风格三条通用手法：**平面元素实体化**（高度图打光）、**排版先于运镜**（先排整版再让相机读）、**一条片只留一个钩子时刻**。

## 四、工具库（lib/）

`gl.js`（WebGL2 + Post 后处理）、`rm.js`（光线步进 + bloom/DOF）、`toon.js`、`morph.js`、`sticker.js`、`hud.js`、`collage.js` + `collage-parts.js`、`glass.js`、`plates.js`、`retro.js`、`pixel.js`、`chrome.js`、`variety.js`、`inkwash.js`、`clay.js`、`blueprint.js`。做新风格先找同管线的工具包，不要从零写。

## 五、命令

在 skill 目录下（或任意目录用 `node "$S\make.js"`）：

```
node make.js list              # 20 种风格
node make.js still 09 6.5      # 单帧检查（改完先用它）
node make.js style 09          # 单风格 10 秒 → out/09.mp4
node make.js cues              # cues 改动后重新导出
node make.js reel all          # 整条展示片
node make.js brand 中文名 ENGLISH
node make.js industry list     # 行业片编号；industry 18a 出单条，ep1–ep4 出一期
```

## 六、四条常见工作流

1. **只换文案**：改 `Reel.cfg({...})`；信息卡改 `comp/meta.js`；换署名 `node make.js brand`。
2. **改节奏**：`cues` 与 `render(t)` 里的时间常量抽成同一个变量，改一处；跑 `node make.js cues` 再出片。
3. **做新风格**：复制同管线 `styles/NN-*/index.html` → 改 `setup` 造素材 → 用 `win/spring/E` 重写时间轴 → 补 `meta.js` / `render.args`。
4. **做行业片**：复制同风格 `industry/*.html`，**换导演方式（镜头、动效、叙事都不同，不能只换文字）**，在 `examples.json` 加一项。

## 七、自查（交给用户前必须做）

1. `still` 渲开头、钩子时刻、结尾三帧，看穿帮/出界/文字被裁/署名。
2. 出片后抽 6–9 帧拼联系表；快速运镜处看有无双重影（子帧不够）。
3. 响度：`ffmpeg -i out/xx.mp4 -af ebur128=peak=true -f null -`，约 -15 LUFS，真峰值 ≤ -1 dBTP。

## 八、性能与常见坑

- SwiftShader 下着色器分支对每个像素都执行：昂贵形状拆成独立循环、循环上限用 uniform、物体包围半径在 JS 预算、能用解析求交就别步进。
- 着色器编译失败时页面像卡死（`__seek` 不出现）：先看 console；JS 常量要在 GLSL 里重定义。
- 造纹理的 2D 画布用 `getContext('2d', { willReadFrequently: true })`。
- `getImageData` 遇 `file://` 图片会污染画布，改 data URL（见 `styles/09-collage/media/media.js`）。
- 3D 风格先 `still` 调好再整段渲染，别一上来就 `style`。

---
作者：肖雄 XIAOXIONG · MIT 协议。本文件为本机/全局安装版，补充了运行环境与 Windows 兼容说明；作者原版保留在 `skills/sy-style-100/SKILL.md`。
