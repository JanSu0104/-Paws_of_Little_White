# v1.0 — 初始版本

**发布日期：** 2026-11-17

（工具：Godot 4.4 编辑器 + 命令行导出；AI 平台：Qoder Desktop AI 编程助手）
> 本行按 v1.4 起生效的「版本记录规范」补记。

## 更新内容

### 核心框架
- 完成 34 个场景文件（Act 1-7）+ 1 个结局场景 + 1 个主菜单
- 统一场景模板：Background → EchoOverlay → DialoguePanel → ChoicePanel
- 34 个 JSON 数据文件按剧情脚本填写完毕（beats、choices、variants）

### 控制器
- **SceneController**：对话打字机效果、选择分支、回照画面自动推进、variant 条件分支（含 `&&` 复合条件）、`flags.!xxx` 否定判断
- **EndingSceneController**：结局画面，显示双视角文本 + 结局图鉴 + 重新开始
- **EchoSceneController**：简化为基类扩展（回照效果由基类根据 `cam` 字段自动处理）

### UI 框架
- **StatusUI**：改为 autoload 自包含，自动创建状态栏（体力/健康/信任/野性/心软）
- **5 个 autoload**：GameManager、StateManager、EventBus、DataLoader、StatusUI

### 数据流
```
主菜单 → Act1 s1_01 → ... → s1_04 → Act2 s2_01 → ... → s6_05 → ending.tscn
```

### 导出平台
- Windows (exe + pck)
- macOS (app bundle)
- Linux (x86_64 + pck)

## 已知问题
- 无美术资源（背景图、角色立绘、CG）
- 无音频（BGM、音效）
- 场景过渡无特效
- 存档/读档 UI 功能待补全
- 设置界面待实现
