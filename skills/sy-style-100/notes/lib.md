# sy-style-100 / lib 技术笔记

口径：2D 库坐标为设计 px（1920×1080，y 向下），内部乘 `K=W/1920`。

## core.js（Reel）
导出：`W/H、RENDER、RS、Q、clamp/lerp/inv/remap、E、spring(t,{k,c,m,v0})、rng、hash、noise1/2、step(t,fps)、win、makeStage、scene({duration,fps,setup,render,before,after,fonts})、canvas2d(parent,{w,h,x,y,scale})→{cv,ctx,begin,k}、svgEl/drawOn/cfg/SVGNS`；渲染期 `__seek/__duration/__fps/__setJitter`、`Reel.jit/ownJitter`。
坑：canvas2d 每帧先 `begin()` 重置状态；k=RS*scale；render 的 t 已按 fps 量化。

## gl.js — WebGL2 封装 + 电影后处理
API：`GL(canvas,{alpha})→{gl,program(fs)→P,texture(w,h,{float}),target,upload}`；`P.use().set(name,v).draw(target,w,h)`，v 支持 number/`{tex,unit}`/vec2-4；`Post(stage,src,o)→{canvas,render(t,ov)}`。
法：①全屏三角，VS 只做 `uv=p*.5+.5`；②亮部 3×3 均值 + `smoothstep(th,th+.25,l)`；③两级 5-tap 高斯，W/4、W/8 各双向共 6 pass；④合成 CA(±k·2d)、3px 扫描线、暗角、逐帧 grain。
用：`vol2/styles/12-synthwave/index.html:21`：`Reel.Post(stage,src,{bloom:.85,th:.55,ca:3,tint:[1,.9,1]})`。
坑：浮点 target 依赖 `EXT_color_buffer_float`；`upload` 每帧全量 `texImage2D`，源与 target 须同尺寸；uniform 名写错静默。

## rm.js — 光线步进 HDR 管线
API：`RM(stage,{scene,uniforms,...})→{canvas,W,H,set(name,v),setArr(name,Float32Array),render(t,ov)}`；scene 内须定义 `vec3 render(vec2 fc)`，可写 `gDepth`；默认 `bloom.6 th1 expo1 vig.35 grain.035 ca.6 bands6 focus5 aperture0 maxCoc0`。
法：①场景 pass 输出 `vec4(rgb,gDepth)`；②按 bands 条 scissor 绘制并逐条 `gl.finish()`；③保能量亮部 `smoothstep(th,th*2+.5,l)/max(l,1e-3)*min(l,8)`；④DOF 48 采样黄金角 2.39996，coc=`|1/focus-1/z|*aperture`；⑤合成 aces→gamma→contrast→sat→gain/lift→暗角→grain+1/255。
用：`industry/05a-gummy.html:433`：`rm.render(t,{focus:fd,aperture:cam.ap,maxCoc:16})`。
坑：`uJit` 的 y 在传给 shader 时取负；int uniform 要用 `{__ints:true,v}`；数组必须走 setArr；`maxCoc>.5` 才开 DOF，aperture/maxCoc 会乘 `W/1216`。

## toon.js（Toon）— 赛璐璐卡通
API：`trk(t,keys)、on2(t,fps=15)、smooth/blob/ell/poly/rrect/bez/qbez、tube(pts,wf)、taper(ctx,pts,w,col,prof)、ink(ctx,path,{fill,shade,sh,lw,hi,noLine})、line、eye、mouth、limb、letter、paintTex(w,h,seed,o)、wash(ctx,path,top,bot,o)、film(W,H)→{weave,flicker,finish}、iris、puff`；均返回 Path2D 或 void。
法：①ink 先粗描边（lw*1.15，偏移 lw*.32/.42），clip 内平移到 `sh` 重填 fill 得月牙影，再 lw*.72 压线；②tube 沿法线 ±wf(u)/2 生成两侧点，端头 arc 封口；③paintTex 三层 noise2 + hash 颗粒 + 横向干刷；④film 预烘 6 张半分辨率灰噪，24fps 轮播，weave ±2.2/2.6px。
用：`industry/01a-coffee.html:193`：`T.ink(ctx,body,{fill:'#fbf6ea',shade:'#dcd2bd',sh:[-10,0],lw:4.5})`；:427 `T.film(W,H)`；:522 `FILM.finish(ctx,t)`。
坑：坐标是设计 px，外部自行 scale(K)；paintTex/film 用 `willReadFrequently`；finish 内部 `setTransform(1,0,0,1)` 复位，须最后调用。

## morph.js（MK）— 粒子形变
API：`N=12000、rnd、sample(drawFn,scale,depth,{n,w=1000,h=520,edge=.38})→Float32Array(N*3)、word、curl、tinted(rgb,r=8,soft=.22)、init(stage,bgA,bgB)、frame(cam,n,each,{bg,under,glow})→主 ctx、vignette`；each 填 `[x,y,z,r,g,b,alpha,size]`，第 9 位为额外模糊（推断）。
法：①每 2px 扫 alpha>128，分 body/edge（±3px），默认 38% 取边缘点；②坐标居中、y 取反、z 随机 ±depth/2；③顺序旋转 yaw→pitch→roll，`F*xr/d`，d<0.25 剔除；④glow 画布 lighter 叠 tinted 圆 sprite，主层 blur(14K)/blur(4K)/原图三遍；⑤DOF `blur=min(1,|d-focus|/dof)`，半径 `(1.25+4.5blur)*size*(F/d)/160`。
用：`industry/06a-gym.html:61`：`const m = MK.frame(cam,N,(i,o)=>{...})`；:13 `MK.init(stage,'#2a0e06','#070302')`。
坑：12000 粒逐粒 `drawImage`，CPU 重；`rnd` 是全局同余，二次 sample 序列会推进；tinted 缓存 key 不含 soft。

## sticker.js（ST）— 模切贴纸
API：`setK(k)、make(draw,w,h,border=18)→{c,all,w,h}、draw(ctx,st{s,x,y,rot,t0,land=.22,big,from,spin,peel},t,{shadow=.38})、emoji/label/num/title/burst/note/round、marker(g,pts,prog,seed,col,lw,head)`。
法：①白边=剪影按 24 方向（半径 border）+12 方向（border/2）叠绘；②all 为纯黑剪影，作阴影；③落位 u<land 时 `lift=1-inQuad`、scale 1.35→1，落定后 `1-.06e^(-18v)cos(40v)`；④阴影 blur(4+16lift)K、偏移 (6+40lift,10+55lift)；⑤高光在 1400² 复用画布 source-in 剪影 + 斜向渐变扫过。
用：`industry/07a-clean.html:41`：`ST.make(ST.title(...),760,140)`；:95 `ST.draw(ctx,s,t,{shadow:.3})`。
坑：make 内坐标乘全局 K；精灵 >1400² 静默丢高光；`ctx.filter` 软件渲染慢；阴影先于贴纸绘制。

## hud.js（HUD）— 点云 HUD
API：`init(stage)→ctx、K/W/H、PX/PY/PZ/PK、add(x,y,z,k=0)、cam{x,y,z,yaw,pitch,roll,F=1050,cx=960,cy=540}、proj→[sx,sy,z]、points(colorFn,{near=2,far=520,clip,pw=1.6,from,to})、line/txt、post(t,gAmt,vig=.55,scan=.18)、title`；色板 `CY/PINK/AMB/GRN/MONO`。
法：①proj 三步旋转后 `ux/rz*F`，y 取负；②points 用 lighter 画方块，深度<40 放大 2×、<90 放大 1.4×；③post 用 9 条随机切片从备份画布错位重绘（±60K*gAmt）+0.35gAmt 红通道叠影；④扫描线每 3px 一行，暗角半径 0.95H。
用：`industry/08a-survey.html:52`：`HUD.cam={x,y,z,yaw,pitch,roll,F:1350,cx:960,cy:600}`；:114 `HUD.post(t,g)`。
坑：并行数组无上限；clip 与裁切都用设计 px；内部已乘 K，外部勿再 scale。

## collage.js（CL）— 纸拼贴实体化
API：`init(stage,{seed})→kit{buildBoard(o)、makePiece(o)、add(pc,x,y,rot,t0,{from,frot,lift,dur})、outline、paperTex、halftone、makeStamp、inkTexture、curl、light(k)、frame(t,cam{x,z,cx,cy,jit,f},Lt,hooks,post)、pose、putPiece、stampAt、doodle、textBlock、PIECES}`。
法：①三张 CPU 画布：albedo、props（R=高度×ZS=255/16，G=gloss，B=tooth）、lift（R=0..LMAX=130）；②高度图 = props.r*16 + lift.r*130，20 步步长×1.29 投影求软影，8 方向×2 距离求 AO；③法线中心差分（pxd=K*camZ），tooth 用 3 阶梯度噪声扰 n.xy*1.1；④gobo 藤影 5 阶 fbm + 窗棂；⑤合成含 8 采样柔光、ACES、CA。
用：`industry/09a-bookshop.html:16`：`const k=CL.init(stage,{seed:9091})`；:149 `k.frame(t,c,Lt,{...})`。
坑：SS=0.86 精灵分辨率；piece 每帧全量重绘；`?dbg=1..5` 可切 albedo/props/高度/光照/法线；lift 用 lighten，仅 >0.5 写。

## collage-parts.js（CP）— 拼贴零件
API：`ransom(k,text,cx,y,t0,{scale,gap,order,dt,seed,specs})、tape(k,x,y,r,len,t0,{h,col,stripe})、dymo(k,txt,x,y,r,t0)、slip(k,lines,x,y,w,h,r,t0,{sides,bg,ruled,y0,x0})、instax(k,img,x,y,r,t0,{w,h,cap,capCN})、cut(k,w,h,pathFn,col,x,y,r,t0,{z,cockle,paint})、circle/blob`。
法：①ransom 用 8 套 SPEC（z 3.4–6.2、gloss .06–.55、撕边 t/c、报纸纹 9px/12px、网点 6px）；②tape 边缘 ±0.6–5px 抖动，70 条纤维；③dymo 逐字测宽 + relief 层 blur .9px 凸字；④instax 按目标比居中裁切，relief 用 `rgb(0,120,0)` 标照片区。
用：`industry/09a-bookshop.html:114`：`CP.ransom(k,C.brand,STOPS[2]-30,430,8.3,{scale:1.45,gap:14,order:[3,1,7,4],dt:.5,seed:12})`；`09b-travel.html:119` instax。
坑：字体依赖 TeX Gyre / Courier 10 Pitch / Noto；ransom 字宽写死（118–140），scale 只缩放；piece pad 10–16，出界即裁。

## glass.js（GLS）— 液态玻璃
API：`init(stage,{ns=10})→{b(壁纸 ctx)、u(UI ctx)、K/W/H/NS、draw(t,shapes,orb)、rr、text}`；shape=`{c,h,r,k,frost,bev,on}`；orb=`[cx,cy,r,strength]`。
法：①单 pass，uniform 数组 `uS[NS]/uP[NS]` 硬编码 10 形；②`sdGlass` 用 smin 合并并插值 frost/bev；③法线 1px 差分，bevel 位移 `min(Rb,40)*1.5*(1-tt)^2.4` 再 +3px 放大；④磨砂 12 采样黄金角均值，色散 `±.09(1-tt)^1.4`；⑤投影下移 18px 求 SDF，`exp(-ds/30)*.2`。
用：`industry/10a-beauty.html:49`：`S.push({c:[x,y],h:[w/2,h/2],r:46,k:60,frost:2,bev:30})`；:163 `g.draw(t,S,L.orb)`。
坑：改 ns 需重编译 shader；y 翻转 `(uRes.y-fc.y)`；壁纸每帧整张上传；UI 层独立绘制，无遮挡关系。

## plates.js（PLATES）— 胶合板挂片
API：`make(stage,{shapes:[{type,p,col}],palette,cyc,light,rm,extra})→{frame(t,plates,cam,dof),rm,NP}`；plate=`{c,q,k,th,vis}`；`Q 四元数、proj、orbit`；type 0–8=矩形/半圆/圆/三角/环/四分之一/点阵/圆角矩形/拱。
法：①包围球剔除→slab 求 z∈[-th,th]→面内 2D SDF 最多 8 步（阈值 2e-4）；②边缘 `1+clamp((o.z+d.z*t)/th*.5+.5)`，5 层胶合色 `fract((e-1)*5)`；③软阴影朝光投影到各片局部面，`smoothstep(-1,1,s/(t*tan(.085)))` 取 min；④环境两矩形柔光箱 7×/1.6×，F0=.035。
用：`industry/11a-studio.html:28`：`PLATES.make(stage,{shapes:PL.map(...),cyc:{fy:-6.5,wz:-2.7,rc:2.2},rm:{sat:1.22}})`；:58 `pl.frame(t,plates(t),cam,{ap,focus})`。
坑：NP 编进 `#define`；uC/uQ/uR 每帧 Float32Array；dof.ap 同时乘 110 与 9；四元数序 `[x,y,z,w]`。

## retro.js（RETRO）— 合成波 + VHS
API：`init(stage,{valley})→{s,o,K/W/H,gl,G,valley(t,{z,sunY,bank,boost,roX,roY,sunOn,hue}),finish(t,glitch,{useCanvas,vig}),chrome、neon(c,str,x,y,size,col,on,o)、palm、star、osd}`。
法：①valley 为独立 pass，110 步 march，`t+=max(dh*.4,.012t)`，t>140 停；②地形=|x| 侧 smoothstep(3,11)×3 阶 vn，高≤11；③网格线宽 `.025+hit*.0016`，辉光 `exp(-(0.5-g)/(lw*3))`；④VHS：240 行量化抖动、滚动带 `exp(-((y-..)/.025)²)`、R/B ±3.5px、亮度色度 6/12px 分离、噪 .07。
用：`industry/12b-carwash.html:86`：`R.valley(t,{z,sunY:.03,bank:-steer*.05,boost,roX:steer*.5,hue})`；:107 `R.finish(t,glitch)`。
坑：overlay 用 `UNPACK_PREMULTIPLY_ALPHA`；vhs 内采样统一 y 翻转；design px 内部乘 K；不启用 valley 时勿调。

## pixel.js（PX）— 索引色像素画
API：`init(stage,{pw=304,ph=171})→{PW,PH,P(ramp,lv),put,get,bump,rect,frame,line,circ,grad,text,tw,cjk,cw,sprite,box,iris,flush,clear,bay,h1,n1,buf,dep}`。
法：①15 组 RAMPS（4–7 级），PAL 为 Uint32；buf/dep 各 PW*PH，put 写 dep；②4×4 Bayer `(B4+.5)/16` 做两色抖动；③text 为 5×7 点阵、字距 6px、5 向描边；④cjk 用 Noto Sans CJK 12px 栅格化 alpha>110 并缓存；⑤flush 查表写 ImageData（Uint32 视图）再放大，`imageSmoothingEnabled=false`。
用：`industry/13a-studio.html:13`：`const X=PX.init(stage)`；:106 `X.flush()`。
坑：flush 前必须 `clear()`；buf 存 PAL 索引不是颜色；CJK 仅 12/16px 清晰；iris 直接写 ramp0 最深色。

## chrome.js（CHROME）— 液态金属
API：`make(stage,{map:'float mapL(vec3)',uniforms,metal,rm,floorTone,warm,extra})→rm`；`common(rm,{ro,ta,f=2.9,roll,mn,mx,sweep,irid,fade,step,metal})`。
法：①包围盒求交后 ≤140 步、步长 uStep=.8、阈值 `.0005+.0007t`；②法线 4-tap tetrahedron ±.0008；③环境=顶箱 2.6×+冷条 2.4×+品红条 2.1×+正面 .85×+地平 .5×；④反射追 ≤40 步做一次互反射，地板再 64 步，菲涅尔 `.05+.95(1-cos)^5`；⑤虹彩 `thinFilm(fbm*1.1+cosT*.6+.18)`。
用：`industry/14a-jewelry.html:77`：`CHROME.common(rm,{ro:cam.ro,ta:cam.ta,f:2.9,mn,mx,sweep:[...,3*sin(...)],irid:.08,step:.8})`；:79 `rm.render(t,{focus,aperture:24,maxCoc:16})`。
坑：mapL 要自己写；uMetal 是 F0 不是 albedo；sweep 强度 0 关闭；纯黑背景无反射会死黑。

## variety.js（VAR）— 综艺花字
API：`init(stage)→{g,K/W/H,vText(str,x,y,size,{fill,s1,s2,s3,depth,depthCol,sc,alpha,gloss,align})、sticker、burst、spark、subtitle、pill、arrowLabel、popIn(t,t0,d=.32)、popOut、punch(t,t0,amt)、clear}`。
法：①vText 在离屏层画 depth 层 10 次偏移 `(i*.55,i*.9)`，三层描边 .34/.2/.075em，纵向渐变填充 + 顶部 source-atop gloss；②sticker 16 方向白边 + emoji+size 缓存；③popIn=`outBack(t,2.2)`，punch=`amt*e^(-7Δt)`；④burst 为 n 个扇形楔（间隔 π/n*.9）。
用：`industry/15a-stirfry.html:137`：`V.clear()`；:141 `V.pill(C.tag,64,58,'rgba(255,92,72,.95)','📍')`；:135 `V.punch(t,4,1)`。
坑：g 是独立覆盖层，必须每帧 clear；vText 每次清空整层，多字要一次画完；letterSpacing 需特性检测。

## inkwash.js（INK）— 宣纸水墨
API：`init(stage)→{d,d0,d1,K/W/H,begin(cam{x,y,z}),on('ink'|'tint'),screen/world,lift(path,a,both),stroke(pts,w,a,p,{ch,tin,tout,press,dry,fade,seed}),dab(x,y,r,a,ch),wash,text(ch,x,y,size,p,o),seal(chars,x,y,s,a,rot),frame(t,o),col}`。
法：①双画布：d0=墨/淡墨/朱砂，d1=三色 tint；②渗化沿 `fbm(w*.035)` 偏移采样，8 采样环形均值 soft，`rim=(k-soft)*2.2` 湿边积墨；③干笔两组高频 vn（.05/.17 与 .17/.05）`smoothstep(.58,.84)*uDry`；④纸纹 = fbm(w*.0022)+两组旋转细纤维；⑤手卷含 44px 绢边与胡桃木年轮。
用：`industry/18a-tea.html:56`：`I.begin(cam)`；:69 `I.stroke(MID,7,.9,E.inOutSine(inv(.5,2.4,t)),{dry:.35,seed:4,tin:.02,tout:.04})`；:221 `I.frame(t,{dry:.55,bleed:7,c1,c2,c3})`。
坑：笔触坐标是画作 px，由 begin 的 transform 换算；stroke 的 p 按弧长非段数；density 必须 additive（begin 已设 lighter）；seal 每次新建 canvas。

## clay.js（CLAY）— 橡皮泥定格
API：`make(stage,{n=24,decalSize,rm,uniforms,extraMap,extraAlbedo})→{rm,set(objs),render(t,cam{p,a,fov,roll},o),decal,decalCv,quat,hex,markDecal}`；obj=`{t 0..11,p,r,s,c,g,k,gloss,fp,sq,pat,matte,scale,hide,bound}`；`drop(t,t0,h,dur)→{y,sq,on}、quat/hex/norm`。
法：①每帧 cullRay 按包围球选 ≤32 件；②同 group 用 smin(k) 熔接，objAlbedo 按 `exp(-(dj-d0)*90)` 混色；③沸腾 `vnoise(p*7.3+frame*1.37)` 双频、幅度 `.010*clamp(.22/R,.3,1)`，12fps；④指纹 `sin(r*260)` 同心环×遮罩，位移 .0009；⑤wrap `(ndl+.45)/1.45` 混 55%，SSS 带 .55，AO 4 步，阴影 34 步。
用：`industry/19a-craft.html:97`：`K=CLAY.make(stage,{n:40,decalSize:[1024,290],rm:{bloom:.16,th:1.5}})`；:100 `K.set(objs(t))`；:102 `K.render(t,cam,{floorType:1,...})`。
坑：n 编进 `#define NOBJ`，超量静默丢；type 4 的 s 被改写为 (r/2, halfH-round)；decal 走 TEXTURE5，先 `markDecal()`。

## blueprint.js（BP）— 图纸变实物
API：`make(stage,{map:'vec2 obj(vec3)',real:'vec3 shadeReal(p,rd,n,id)',detail,uniforms,fns,floor,floorY,bg,foc,rm})→{rm,FOC}`；`overlay(stage,FOC)→{ctx,begin,camera,project,dim,callout,axis,title,INK}`。
法：①marchBP ≤160 步、步长 *.9，记录最小 `|d|/(t*px)` 得轮廓"近失"线 `smoothstep(1.7,.55,mw)`；②折痕在切向 ±t*px*2.2 取法线，`smoothstep(.93,.7,min dot)`；③图纸底为深蓝渐变 + 54/10.8 格双层网格 + fbm2；④揭示沿 uRevDir 点积 `smoothstep(uRevA,uRevA-.35)`，尖端高斯 +2.2 蓝；⑤uScan 与 `1-fc.y/uRes.y` 比较，±.004 混合。
用：`industry/20a-home.html:25`：`const B=BP.make(stage,{...})`；:104 `BP.overlay(stage,B.FOC)`；:131 `B.rm.render(t,{focus,aperture:t>8?8:0,maxCoc:t>8?6:0})`。
坑：obj 返回 `vec2(距离,部件 id)`；px=`2/(res.y*FOC)`，overlay 必须同 FOC；uRevA/uRevB 是世界点积量纲；floor/bg 是模板字符串，勿用反引号。

## 跨库约定
- 坐标：设计 px 1920×1080、y 向下；shader 内 `fc=gl_FragCoord+uJit`（y 向上），转设计坐标 `(fc.x,uRes.y-fc.y)/uK`。canvas 像素=`1920*RS`，CSS 恒 1920×1080，缩放由 stage transform 负责。
- 抖动：`__setJitter(dx,dy)` 写 `Reel.jit`，传 shader 时 y 取负；自抖动场景置 `Reel.ownJitter=true`。
- 公共 GLSL（rm.js COMMON，RM 自动前置）：hash11/12/13/33、vnoise/vnoise2、fbm(4 阶)/fbm2(5 阶)、smin/smax、sd* 系列、rotX/Y/Z、camMat(ro,ta,roll)、schlick、thinFilm、aces。clay/plates/chrome/blueprint 各自又内联一份 hash/gnoise。
- 后处理顺序：scene→DOF→亮部→两级高斯(1/4、1/8)→CA/bloom→expo→aces→gamma→contrast/sat/gain/lift→暗角→grain；Post 为简化版（无 expo/aces）。
- 时间：只用传入 t；定格 `floor(t*fps)/fps`（core.step、Toon.on2）。
- 字体：Noto Sans/Serif CJK SC、Inter、DejaVu Mono、Noto Color Emoji、TeX Gyre、Lora；scene 的 `fonts` 先 `document.fonts.load`。
- 覆盖层：独立 canvas，left/top 0，每帧自行 clear。
