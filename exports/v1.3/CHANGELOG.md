# v1.3 — Bug 修复与优化

**发布日期：** 2026-11-17

（工具：Godot 4.4 命令行导出 + 编辑器内手动测试；AI 平台：Qoder Desktop AI 编程助手）
> 本行按 v1.4 起生效的「版本记录规范」补记。

## 更新内容

### Bug 修复
- **打字机动画逻辑**：修复动画完成前可跳过的问题，现在必须等待动画完成才能点击继续
- **StatusUI 信号连接**：移除重复的 EventBus 信号连接，只连接 GameManager
- **StatusUI 鼠标穿透**：添加 `mouse_filter = MOUSE_FILTER_IGNORE`，防止状态栏阻挡游戏输入
- **StatusUI 刷新时机**：添加 `game_started` 信号连接，确保重新开始游戏时状态栏正确刷新
- **场景 UID 冲突**：为所有 34 个场景文件生成唯一 UID，避免 Godot UID 系统冲突

### 优化
- 场景切换流程更加稳定
- 输入处理更加可靠（鼠标点击 + 空格键）
- 结局图鉴跨游戏保留（reset_state 不清除 ending_gallery）

## 验证结果
- ✅ v1.0 导出文件完整（Win/Mac/Linux）
- ✅ v1.1 导出文件完整（Win/Mac/Linux）
- ✅ 34 个 JSON 数据文件全部通过验证
- ✅ 所有场景文件 UID 唯一

## 导出平台
- [x] Windows
- [x] macOS
- [x] Linux
