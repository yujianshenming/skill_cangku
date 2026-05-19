# skill_cangku

这是一个用于集中存放中文 AI Skill 的公开仓库。目前主要收录面向中医药方向的两个 skill：

- `smart-herb-identification`：智能识药与中药鉴别 skill
- `tcm-cultural-creative-design`：中医药文创设计 skill

这些 skill 面向中文用户和中文大模型场景设计，尤其考虑了 Qwen/通义千问等中文多模态模型的调用方式。仓库内容以可复用、可讲解、可比赛展示、可继续扩展为目标。

## 目录结构

```text
skill_cangku/
├─ smart-herb-identification/
│  ├─ SKILL.md
│  ├─ agents/
│  │  └─ openai.yaml
│  ├─ references/
│  │  ├─ case-handling.md
│  │  ├─ examples.md
│  │  ├─ identification-workflow.md
│  │  ├─ model-usage.md
│  │  ├─ report-template.md
│  │  └─ pharmacopoeia/
│  │     └─ 中国药典.pdf
│  └─ scripts/
│     └─ build_report.mjs
│
├─ tcm-cultural-creative-design/
│  ├─ SKILL.md
│  ├─ agents/
│  │  └─ openai.yaml
│  ├─ references/
│  │  ├─ carrier-adaptation.md
│  │  ├─ design-doc-template.md
│  │  ├─ evidence-and-safety.md
│  │  ├─ examples.md
│  │  ├─ image-input-workflow.md
│  │  ├─ qwen-output-contract.md
│  │  ├─ symbol-extraction.md
│  │  ├─ test-cases.md
│  │  ├─ vector-pattern-spec.md
│  │  └─ visual-translation.md
│  └─ scripts/
│     └─ build_design_doc.mjs
│
└─ README.md
```

## Skill 1：智能识药

路径：

```text
smart-herb-identification/
```

### 目标

根据用户上传的药用植物、中药材、饮片、炮制品、粉末、包装标签或疑似伪品图片，进行：

- 中药材身份识别
- 真伪鉴别
- 质量风险判断
- 相似药材或伪品对比
- 药典要点核对
- 中文结构化鉴别报告生成

### 设计思路

该 skill 不只是回答“这是什么药”，而是引导模型按中药鉴别逻辑输出：

```text
图片观察 -> 初步判断 -> 关键证据 -> 相似品对比 -> 真伪与质量风险 -> 补充验证建议 -> 安全说明
```

### 主要能力

- 支持鲜活植物、干燥药材、饮片、炮制品、粉末、包装标签等输入。
- 支持置信度表达：高 / 中 / 低 / 证据不足。
- 对粉末、混合样、模糊图、有毒药材等场景进行风险控制。
- 支持使用《中国药典》作为参考资料。
- 输出中文鉴别报告，而不是只输出药材名称。

### 安全边界

- 不替代药典法定检验、实验室检测或专业机构鉴定。
- 不提供医疗诊断、处方建议或自行用药指导。
- 对有毒药材、来源不明样品、粉末样品和疑似质量异常样品保持谨慎。

## Skill 2：中医药文创设计

路径：

```text
tcm-cultural-creative-design/
```

### 目标

根据用户输入的关键词、图像、药材、古籍、典故、炮制工艺、传统器物、诊疗工具或应用载体，提取中医药文化符号，并生成可用于文创产品开发的中文设计文档。

### 设计思路

该 skill 将中医药文化转化为设计语言：

```text
输入识别 -> 文化素材提取 -> 来源可信度判断 -> 视觉符号转译 -> 矢量纹样规格 -> 载体适配 -> 设计文档输出
```

### 主要能力

- 从经典理论、古籍文献、药用植物、中药材、炮制技艺、诊疗实践和传统器物中提取文化元素。
- 将文化元素转化为视觉符号、纹样、配色、版式和工艺建议。
- 支持服饰、文具、包装、数码产品、家居、展陈、文旅纪念品等载体。
- 支持图像输入时先分析可见对象，再进行文化联想和设计转译。
- 支持输出创意素材库、灵感方向矩阵、来源可信度表和矢量纹样参数表。

### 安全边界

- 中医药内容只作为文化和设计素材，不输出治疗承诺。
- 不伪造古籍原文、确切出处、非遗传承信息或药材功效。
- 涉及古籍图像、博物馆藏品或现成图谱时，建议进行版权核查和原创化再设计。

## Skill 文件说明

每个 skill 通常包含：

```text
SKILL.md
agents/openai.yaml
references/
scripts/
```

### SKILL.md

skill 的核心入口文件，包含：

- `name`
- `description`
- 使用目标
- 工作流程
- 输出格式
- 安全边界
- 质量要求

其中 `description` 是触发描述，用于告诉模型或系统什么时候应该调用该 skill。

### agents/openai.yaml

用于展示 skill 的中文名称、简短说明和默认调用提示。

### references/

存放详细参考资料，例如：

- 工作流
- 输出模板
- 示例
- 风险规则
- 复杂场景处理方式
- 模型适配规范

### scripts/

存放可复用脚本，用于把结构化 JSON 数据转换为 Markdown 报告或设计文档骨架。

## 使用方式

可以把对应 skill 目录放入支持 skill 的模型或应用环境中使用。典型调用方式包括：

```text
Use $smart-herb-identification 根据我上传的中药材图片，生成中文真伪鉴别与质量风险报告。
```

```text
Use $tcm-cultural-creative-design 根据“九蒸九晒”和手机壳载体，生成中医药文创设计文档。
```

## 后续维护原则

- 新 skill 应放在独立目录中。
- 每个 skill 至少包含 `SKILL.md`。
- 复杂 skill 建议包含 `references/` 和必要的 `examples.md`。
- 面向中文模型的 skill 应优先使用简体中文，并明确输出结构。
- 涉及医学、中药、古籍、非遗、版权等内容时，应加入边界说明。

## 敏感信息注意事项

本仓库是公开仓库。提交前请注意不要包含：

- API key
- token
- 密码
- `.env` 文件
- 私人身份信息
- 未授权的私有资料
- 不应公开的商业文件

仓库已配置 `.gitignore`，会默认忽略常见密钥文件、环境变量文件、压缩包、临时检查目录和依赖目录。但提交前仍建议人工检查一次。

## 当前状态

当前仓库包含两个中医药方向 skill，均已具备：

- 中文触发描述
- 中文模型适配说明
- 结构化输出模板
- 示例输出
- 风险边界说明
- 可扩展目录结构

后续可以继续加入新的中医药、文化设计、图像理解或知识工作流类 skill。
