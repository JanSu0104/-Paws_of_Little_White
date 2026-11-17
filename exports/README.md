# 游戏导出包

本文件夹包含《小白：流浪猫生存物语》的多平台导出版本。

## 文件夹结构

```
exports/
├── windows/     # Windows 版本 (.exe)
├── macos/       # macOS 版本 (.app)
└── linux/       # Linux 版本 (.x86_64)
```

## 导出步骤

### 1. 安装导出模板

在 Godot 编辑器中：
- 菜单栏 → `编辑器` → `管理导出模板`
- 点击 `下载并安装`

或手动下载：[godotengine.org/download](https://godotengine.org/download)

### 2. 导出项目

1. 打开 Godot 编辑器，导入项目
2. 菜单栏 → `项目` → `导出`
3. 选择目标平台预设：
   - **Windows Desktop** → 导出到 `exports/windows/`
   - **macOS** → 导出到 `exports/macos/`
   - **Linux** → 导出到 `exports/linux/`
4. 点击 `导出项目`

### 3. 运行导出的游戏

**Windows:**
```
双击 小白流浪猫生存物语.exe
```

**macOS:**
```
双击 小白流浪猫生存物语.app
# 如果提示"无法验证开发者"，右键 → 打开
```

**Linux:**
```bash
chmod +x 小白流浪猫生存物语.x86_64
./小白流浪猫生存物语.x86_64
```

## 当前版本说明

**版本：** v0.1 Demo
**可玩内容：** Act 1（4 个场景）
**已知限制：**
- 仅 Act 1 可玩，Act 2-7 数据为空
- 无背景图、精灵动画、音效
- 结局场景未实现（s1_04 结束后显示文字）

## 分发建议

### Windows
- 打包为 `.zip` 文件
- 包含 `.exe` 和 `.pck` 文件（如果未嵌入）

### macOS
- 打包为 `.dmg` 或 `.zip`
- 需要代码签名和公证才能在其他 Mac 上运行（未签名只能本地运行）

### Linux
- 打包为 `.tar.gz` 或 `.zip`
- 确保 `.x86_64` 文件有执行权限

## 完整发布清单

- [ ] 补全 Act 2-7 场景数据
- [ ] 实现结局场景 UI
- [ ] 添加美术资源（背景、精灵、UI）
- [ ] 添加音频（BGM、音效）
- [ ] macOS 代码签名和公证
- [ ] Windows 代码签名（可选）
- [ ] 编写游戏说明文档
- [ ] 创建发布页面（itch.io / Steam）
