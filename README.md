# DSH Skills

三个第三方 AI 技能（Agent Skills 格式），整理为可直接放进 DeepSeek Harness（DSH）用户技能目录的形态。**非本人开发**，仅做整理与适配；版权与许可见下方与各目录内 `LICENSE`。

## 包含什么

| 目录 | 技能名 | 用途 | 上游 |
|---|---|---|---|
| `skills/sy-style-100` | `sy-style-100` | 纯代码做视频：确定性 HTML 场景、逐帧渲染、程序合成配乐，20 种风格 × 两期 + 60 条行业广告片 | [xiaoxiong20xx-code/sy-style-100](https://github.com/xiaoxiong20xx-code/sy-style-100) |
| `skills/apple-design-hig` | `apple-design-hig` | 按 Apple HIG 审查/改进 UI，124 页规范快照，输出带 `文件 › 章节` 引用与严重度分级 | [dickwu/apple-design-skill](https://github.com/dickwu/apple-design-skill) |
| `skills/apple-design-fluid` | `apple-design-fluid` | 把 WWDC 流体界面原则翻译到 Web：弹簧、速度交接、动量投影、材质、排版 | [emilkowalski/skills](https://github.com/emilkowalski/skills) 的 `skills/apple-design` |

> 两个上游仓库的 skill 都叫 `apple-design`，装在同一目录会重名互相遮蔽，这里按用途改成 `-hig` / `-fluid`。

## 安装到 DSH

把三个目录复制到 DSH 用户技能根即可，新会话自动可见：

```powershell
Copy-Item .\skills\* "$env:USERPROFILE\.dsh\skills\" -Recurse -Force
```

`sy-style-100` 这里只含文档快照（SKILL.md / KNOWLEDGE.md / REFERENCE.md / notes）。**可运行仓库本体**需另行克隆上游仓库，并在命令里指向它：

```powershell
git clone https://github.com/xiaoxiong20xx-code/sy-style-100 "$env:USERPROFILE\.trae-cn\skills\sy-style-100"
node "$env:USERPROFILE\.trae-cn\skills\sy-style-100\make.js" still 09 6.5
```

## 用法

技能是按需加载的：平时只出现在技能目录里，命中时才读全文。

- 「用 apple-design-hig 审这个登录页」→ 五视角审查 + 引用 + Critical/High/Medium/Low
- 「用 apple-design-fluid 把抽屉改成可打断的弹簧」→ 参数与实现
- 「用 sy-style-100 渲染 09 风格 10 秒片」→ 改文案/节奏/出片

## 许可

三个上游均为 **MIT**，可免费使用、修改、商用；转载或二次分发请保留原作者署名（见 `NOTICE.md`）。本仓库不是 Apple 官方规范，也不代表上游作者。

## 目录

```
skills/
  apple-design-hig/     SKILL.md + references/（124 页）+ scripts/ + LICENSE
  apple-design-fluid/   SKILL.md + LICENSE
  sy-style-100/         SKILL.md + KNOWLEDGE.md + REFERENCE.md + notes/（12 篇）+ LICENSE
```
