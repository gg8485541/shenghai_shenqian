# AGENTS.md

## 引擎基线

- 引擎版本：**Godot 4.8**（渲染后端：`GL Compatibility`，以 2D / 2.5D GDScript 开发为主）。

## 本地 Godot 4.8 官方文档指引

- 文档目录：`docs/godot-4.8-md/`（已通过 `.gdignore` 避开 Godot 扫描，并通过 `.gitignore` 排除在 Git 与默认全局代码搜索之外）。
- 总索引：`docs/godot-4.8-md/README.md`（共 1,638 篇官方 Markdown 文档）。

### 查文档规则

1. **优先核对 4.6–4.8 细节**：当对 Godot 4.6–4.8 的 API 签名、节点/绘制方法、`CanvasItem` Shader 内置函数、GDScript 语法、`GL Compatibility` 行为差异或引擎报错不确定时，先查本地 `docs/godot-4.8-md/`，不要仅凭旧版本记忆猜测。
2. **定向查阅，避免通扫**：先在 `docs/godot-4.8-md/README.md` 或按文件名定位目标文档，再只读取相关的 `.md` 文件；日常搜索项目代码时不要对 `docs/godot-4.8-md/` 做无限制全文搜索。

### 常用入口

- 全量章节索引：`docs/godot-4.8-md/README.md`
- 版本变更与破坏性更新：`docs/godot-4.8-md/gdd_0078_Upgrading_from_Godot_4.6_to_Godot_4.7.md`、`docs/godot-4.8-md/gdd_0079_Upgrading_from_Godot_4.7_to_Godot_4.8.md`
- GDScript 参考：`docs/godot-4.8-md/gdd_0309_GDScript_reference.md`
- 2D 绘制与 Shader：`docs/godot-4.8-md/gdd_0558_CanvasItem.md`、`docs/godot-4.8-md/gdd_0390_CanvasItem_shaders.md`
