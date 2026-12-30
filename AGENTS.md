# AGENTS.md

## 引擎基线

- 引擎版本：**Godot 4.8**（渲染后端：`GL Compatibility`，以 2D / 2.5D GDScript 开发为主）。
- 工程约定：主场景 `res://menu.tscn`，分辨率 `1600×900`（`canvas_items`），Autoload `AudioHub`（`audio_manager.gd`），回归测试脚本按 `*_tests.gd` 组织。

## 本地 Godot 4.8 官方文档指引

- 文档目录：`docs/godot-4.8-md/`（已通过 `.gdignore` 避开 Godot 扫描，并通过 `.gitignore` 排除在 Git 与默认全局代码搜索之外）。
- 总索引：`docs/godot-4.8-md/README.md`（目录共 1,638 篇 `gdd_*.md` 官方文档，`README.md` 索引覆盖其中 1,560 篇）。
- 换机复原：若本机拉取仓库后不存在 `docs/godot-4.8-md/`，将原始文档目录 `Godot Engine 4.8 documentation in English MD` 移至 `docs/godot-4.8-md/`，并在目录内新建空文件 `.gdignore`。

### 查文档规则

1. **优先核对 4.4–4.8 细节**：当对 Godot 4.4–4.8 的 API 签名、版本迁移差异、节点/绘制方法、`CanvasItem` Shader 内置函数、GDScript 语法、`GL Compatibility` 行为差异或引擎报错不确定时，先查本地 `docs/godot-4.8-md/`，不要仅凭旧版本记忆猜测。
2. **定向查阅，避免通扫**：优先在 `docs/godot-4.8-md/README.md` 定位目标文档；因 `README.md` 漏列了 78 篇子页，索引未命中时直接按目录文件名 `gdd_*关键词*.md` 检索，再只读取相关的 `.md` 文件。由于该目录位于 `.gitignore` 中，使用默认遵循 `.gitignore` 的搜索工具时需显式指定 `docs/godot-4.8-md/` 路径，同时避免对其做无限制全文通扫。

### 常用入口

- 全量章节索引：`docs/godot-4.8-md/README.md`
- 版本变更与破坏性更新：`docs/godot-4.8-md/gdd_0076_Upgrading_from_Godot_4.4_to_Godot_4.5.md`、`docs/godot-4.8-md/gdd_0077_Upgrading_from_Godot_4.5_to_Godot_4.6.md`、`docs/godot-4.8-md/gdd_0078_Upgrading_from_Godot_4.6_to_Godot_4.7.md`、`docs/godot-4.8-md/gdd_0079_Upgrading_from_Godot_4.7_to_Godot_4.8.md`
- GDScript 参考：`docs/godot-4.8-md/gdd_0309_GDScript_reference.md`、`docs/godot-4.8-md/gdd_0524_@GDScript.md`
- 2D 绘制与 Shader：`docs/godot-4.8-md/gdd_0558_CanvasItem.md`、`docs/godot-4.8-md/gdd_0090_Custom_drawing_in_2D.md`、`docs/godot-4.8-md/gdd_0390_CanvasItem_shaders.md`、`docs/godot-4.8-md/gdd_0387_Built-in_shader_functions.md`、`docs/godot-4.8-md/gdd_0401_Screen-reading_shaders.md`、`docs/godot-4.8-md/gdd_1066_ShaderMaterial.md`
- 常用类与命令行：`docs/godot-4.8-md/gdd_1566_Tween.md`、`docs/godot-4.8-md/gdd_0774_SubViewport.md`、`docs/godot-4.8-md/gdd_0878_AudioStreamGenerator.md`、`docs/godot-4.8-md/gdd_0066_Command_line_tutorial.md`
