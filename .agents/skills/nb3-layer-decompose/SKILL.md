---
name: nb3-layer-decompose
description: 使用 Gemini Nano Banana 3 (gemini-nano-banana-3) 进行生图或将整张场景背景、BOSS/立绘拆分为像素对齐的 2.5D 分层透明 PNG，包含默认免费额度优先与额度耗尽即停规则、对称补边、透明度品控与拼接表目视验收。用于 NB3 生图、生成或补齐分层素材。
---

# Nano Banana 3 生图与 2.5D 图片拆层

用于通过 Nano Banana 3 生成原画/立绘素材，或将平面场景图、整体立绘拆为严格像素对齐、可直接供 2.5D 视差或网格变形使用的多层 PNG。拆层验收通过后，再交由 `godot-layered-25d` 接入引擎。

## 额度与调用渠道规则（硬约束）

1. **默认仅用免费额度**：凡涉及 Nano Banana 3 的**生图**或**拆图层**任务，默认必须优先使用 **Antigravity 内置生图能力（`image-generator` subagent / 账号自带免费额度）**；**严禁**在未获用户明确允许时直接调用付费 `GEMINI_API_KEY` 接口（`generativelanguage.googleapis.com`）或运行消耗付费 API 的本地脚本（如 `tools/gen_nb25d_layers.py`、`tools/gen_diver_layers.py`、`build/gen_sprite.py`）。
2. **没额度立即停止**：当免费额度用尽或触发配额/限流错误（如内置 `image-generator` 提示额度不足、或接口返回 `HTTP 429` / `RESOURCE_EXHAUSTED` / quota exceeded）时，**必须立即停止**当前生图或拆层任务，向用户汇报已完成内容与剩余待处理项；严禁自动切换到付费 `GEMINI_API_KEY`、严禁消耗其他付费渠道/额度，也不要擅自降级改用其他生图模型硬凑。
3. **仅用户明确允许时启用付费 API**：只有当用户在当前对话中**明确指示**“使用付费 API / 使用 `GEMINI_API_KEY` 继续”时，才允许运行直连 `GEMINI_API_KEY` 的本地脚本，且必须显式传入 `--allow-paid-api`；即使启用付费 API 后，一旦返回 `429` 或额度耗尽错误，脚本与代理也须立即熔断停止、不得继续重试。

## 适用边界

- **适合拆层**：单张完整战斗/菜单场景背景、大尺寸整体立绘或 BOSS 躯干（尤其是带披风、裙摆、背架、前后肢纵深关系的主体）。
- **不适合拆层**：高度模块化、实时换装的拼装主角（如 `diver.gd`），以及同屏多单位、尺寸较小且已有骨骼/拆件切图的普通怪与精英；被 UI 大幅遮挡的界面底图亦属低优先。

## 预处理与比例补边

1. 若目标位于大图集内，先按代码中的精确 `Rect2` 裁切出独立单图。
2. 对非模型原生比例的透明立绘/BOSS，在送入模型前于透明画布上**对称补边**到最接近的支持比例（`16:9`、`3:2`、`4:5`、`9:16`、`1:1`），避免模型自动裁切、居中或拉伸。
3. 收到输出后，将每层缩放回补边尺寸，再按完全相同的偏移反裁回原始精确像素尺寸。

## API 参数与提示词

- **调用渠道**：默认优先使用 Antigravity 内置 `image-generator`（免费额度）；仅当用户明确同意使用付费 API 时，才复用或扩展工程脚本 `tools/gen_nb25d_layers.py` / `tools/gen_diver_layers.py`（依赖 `GEMINI_API_KEY`，且必须显式传入 `--allow-paid-api`）。
- 付费直连脚本内置额度熔断：遇到 `HTTP 429` 或 `RESOURCE_EXHAUSTED` / quota 错误立即终止并取消剩余并发任务，不重试。
- 接口：`POST https://generativelanguage.googleapis.com/v1beta/interactions`，请求头带 `Api-Revision: 2026-05-20`，单次超时 ≥ 600s。
- 关键参数：`model: "gemini-nano-banana-3"`、`response_modalities: ["text", "image"]`、`generation_config: {"thinking_level": "high"}`、`response_format` 设 `mime_type: "image/png"`、`image_size: "2K"` 及匹配 `aspect_ratio`。
- **背景模式规则**：
  - 不透明场景背景：**省略 `background`**（保持 L0 为不透明远景，L1/L2 返回原生透明 RGBA）。
  - 透明立绘 / BOSS：显式设置 `background: "transparent"`（所有图层均返回透明 RGBA）。
- **提示词必含约束**：明确按从远到近输出固定层数（通常 3 层：远/中/近或背/躯干/前）；严禁重新居中、裁切、缩放、旋转或改动原画风与配色；要求干净补全被前景遮挡的区域，防止视差移动露底。

## 品控与交接

1. **自动校验**：从响应 `steps` 提取全部图片，校验返回层数与预期一致；对所有透明层清理 `alpha < 16` 稀疏杂点（置零 RGBA），并检查 `mean_alpha < 0.97` 以拦截白底/黑底不透明贴纸。校验失败时自动追加强调说明重试。
2. **目录落盘**：保留原始拆层结果至 `docs/nb25d-inbox/<target>/{0,1,2}.png`，并将对齐裁剪后的生产 PNG 写入对应 `art/<zone>/depth/` 目录（背景 L0 存 RGB，其余透明层存 RGBA8）。
3. **目视验收**：生成棋盘格底色的 `[原图 | L0 | L1 | L2 | 合成]` 拼接对照表（如 `build/nb25d_check_*.png`），**必须逐张看图确认**轮廓对齐、无缺件、无残影白边且重合成与原图一致后，再进入 `godot-layered-25d` 接入与校准。
