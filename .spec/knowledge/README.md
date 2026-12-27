---
name: knowledge
description: 项目知识库导航——查"某事怎么做"(standards)或"某功能怎么设计的"(features)时,从这里找到对应 .md
metadata:
  type: index
---

# Knowledge(项目知识库 · 导航)

本文件是 `knowledge/` 下所有 .md 的导航 meta:一行描述 + 路径,按需下钻。

> **导航行与各文档 frontmatter `description` 同一句话口径,只写「是什么 + 何时查」。** 交付历史在 git,不进文档;长度 / status 枚举 / 登记覆盖 / 链接可达由 `/lumio:lint` 机械校验。

## standards/(开发规范 · 要遵守的「怎么做」)

| 文档 | 一句话 |
|------|--------|
| [`standards/workflow.md`](standards/workflow.md) | 项目改动、同步与知识记录约定，开始开发或交接前查。 |
| [`standards/code-style.md`](standards/code-style.md) | 项目的目录边界、代码与文档约定，改脚本、资源或文档时查。 |
| [`standards/testing.md`](standards/testing.md) | 代码检查、原速全幅预览与选帧验收，交付改动前查。 |

## features/(功能设计与记录 · 供了解)

| 文档 | 一句话 |
|------|--------|
| [`features/_TEMPLATE.md`](features/_TEMPLATE.md) | 新功能文档模板——新增功能记录时照此建,放对 领域 / 模块 |

| [`features/forgotten-land.md`](features/forgotten-land.md) | 遗忘之地的世界观，设计舞装、舞台、英雄之旅与沿途遭遇时查。 |
| [`features/stickman-production.md`](features/stickman-production.md) | 骨骼火柴人、舞装制作与统一预览。 |
| [`features/stickman-parts.md`](features/stickman-parts.md) | 原包 90 套舞装、分件检索和绑定核对。 |
| [`features/vfx-handoff.md`](features/vfx-handoff.md) | 游戏特效、网页候选和跨机交接资料，改演出或换电脑前查。 |
| [`features/web-migration-repair-20261225.md`](features/web-migration-repair-20261225.md) | 网页迁移中气焰居中、光束尺度与太阳拳动作的当前实现和验收边界，续做或排查这些项时查。 |

## lessons(经验教训 · 复发问题暂存区)

| 文档 | 一句话 |
|------|--------|
| [`lessons.md`](lessons.md) | 经验教训:reviewer 反复退回的同类问题与 Agent 常犯坑——开工前与复盘沉淀时查 |

---

新增或修改知识文档时填写 frontmatter，同步本导航。决策记录放在 [decisions](../decisions/README.md)。
