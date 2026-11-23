# v1.1 — 框架完善与全场景数据填充

**发布日期：** 2026-11-17

（工具：Godot 4.4 命令行导出 + Python 批量生成场景文件；AI 平台：Qoder Desktop AI 编程助手）
> 本行按 v1.4 起生效的「版本记录规范」补记。

## 更新内容

### 新增场景
- 补全 Act 2-7 共 30 个场景的 JSON 数据（原为空壳）
- 新增缺失场景：s2_04、s3_04、s4_04、s4_05、s5_04、s6_04、s6_05
- 创建 34 个场景 .tscn 文件（Act 1-7）+ 1 个结局场景

### 核心框架
- **统一场景模板**：template_scene.tscn，所有场景共用标准布局
- **SceneController 重构**：
  - 支持回照画面自动推进（无 choices 时读取 "next" 字段）
  - 支持 variant 条件分支（含 `&&` 复合条件）
  - 支持 `flags.!xxx` 否定判断
  - 打字机动画改用 tween_method
- **EndingSceneController**：全新结局场景，显示双视角文本 + 结局图鉴 + 重新开始
- **EchoSceneController**：简化为基类扩展（回照效果由基类根据 `cam` 字段自动处理）

### UI 系统
- **StatusUI 重构**：改为 autoload 自包含，自动创建状态栏，不依赖场景节点
- **新增 autoload**：StatusUI（共 5 个 autoload）

### 数据修复
- 修复 s6_03 variant 条件重叠问题（heart >= 55 和 heart >= 70 互斥）
- GameManager 新增 `counts` 效果支持（pack_bond 计数）

### 版本管理
- 建立 exports 版本管理系统（v1.0、v1.1...）
- 每次更新创建独立文件夹 + CHANGELOG.md

## 场景流程

```
主菜单 → Act1 (4场景) → Act2 (4场景) → Act3 (4场景) → 
Act4 (5场景) → Act5 (4场景) → Act6 (5场景) → 结局
```

## 导出平台
- [x] Windows
- [x] macOS
- [x] Linux

## 已知问题
- 无美术资源（背景图、角色立绘、CG）
- 无音频（BGM、音效）
- 场景过渡无特效
- 存档/读档 UI 功能待补全
- 设置界面待实现
