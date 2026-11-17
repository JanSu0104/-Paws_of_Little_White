# v05 — Web 演示原型

> 阶段目标：快速制作一个可在浏览器运行的演示版本

## 做了什么

1. 使用纯 HTML + CSS + JavaScript 创建可玩 Demo
2. 实现 Act 1 的 4 个场景（s1_01 ~ s1_04）
3. 实现基础对话系统、选项系统、变量追踪
4. 实现像素风格 UI
5. 部署为静态网页，可直接分享链接

## AI 工作流

### Prompt 1：生成 Web Demo
```
帮我用纯 HTML + CSS + JavaScript 创建一个游戏演示版本：
- 实现 Act 1 的 4 个场景（s1_01 ~ s1_04）
- 像素风格 UI（320×180 逻辑分辨率，CSS 放大）
- 对话系统（逐字显示效果）
- 选项系统（2-3 个选项，影响变量）
- 变量追踪（体力/健康/信任/野性/心软度）
- 场景切换（淡入淡出效果）
- 单文件 index.html，方便部署

场景数据直接内嵌在 JS 中。
```

### Prompt 2：像素风 UI 设计
```
设计像素风格的 CSS：
- 字体：使用等宽字体或像素字体
- 颜色：暖色调，符合冬季氛围
- 对话框：半透明黑色背景，白色边框
- 选项按钮：像素风格，hover 效果
- 状态条：简单的进度条显示变量
- 整体尺寸：320×180，使用 CSS transform 放大到全屏
```

## 技术实现

### 架构
```
index.html
├── <style>        # 像素风 CSS
├── <div id="game"> # 游戏容器
│   ├── #background    # 背景层
│   ├── #dialogue      # 对话框
│   ├── #choices       # 选项区
│   └── #status        # 状态条
└── <script>       # 游戏逻辑
    ├── SCENES       # 场景数据
    ├── gameState    # 状态管理
    ├── showDialogue()
    ├── showChoices()
    ├── applyEffects()
    └── nextScene()
```

### 核心功能
1. **对话系统** — 逐字显示，点击跳过
2. **选项系统** — 动态生成按钮，点击触发效果
3. **变量系统** — 对象存储，实时更新 UI
4. **场景切换** — CSS 淡入淡出动画
5. **状态持久化** — localStorage 存档（可选）

## 产出物

- `index.html` — 完整的可玩 Web Demo（~26KB）
- 可直接部署到 GitHub Pages / Netlify / Vercel

## 部署方式

```bash
# 方式 1：本地打开
open index.html

# 方式 2：GitHub Pages
git add index.html
git commit -m "Add web demo"
git push
# 在 GitHub 仓库设置中启用 Pages

# 方式 3：Netlify
# 拖拽 index.html 到 Netlify Drop

# 方式 4：Vercel
vercel deploy
```

## 踩过的坑

1. **文件太大** — 最初想把所有场景数据放 JSON，后来改为内嵌 JS（单文件更方便）
2. **像素字体模糊** — 需要设置 `image-rendering: pixelated`
3. **移动端适配** — 需要添加 viewport meta 和触摸事件支持

## 复用建议

1. **先做 Web Demo 再做 Godot 版** — Web 版迭代快，适合验证设计
2. **单文件部署** — index.html 包含一切，方便分享和测试
3. **像素风 CSS 可复用** — 做个模板，以后项目直接用
4. **数据内嵌 vs 外部加载** — Demo 阶段内嵌，正式版再拆分

## 与 Godot 版的关系

Web Demo 用于：
- 快速验证玩法
- 比赛提交作品（如果时间不够做 Godot 版）
- 分享给非技术人员进行测试

Godot 版用于：
- 正式发行
- 完整功能（存档、多结局、回照画面）
- 导出到 Steam / itch.io

## 时间参考

- AI 交互：约 20 分钟
- 人工调整：约 30 分钟
- 总计：~50 分钟
