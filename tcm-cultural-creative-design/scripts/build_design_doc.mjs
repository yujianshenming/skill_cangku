#!/usr/bin/env node

import { readFileSync } from "node:fs";

const inputPath = process.argv[2];

function usage() {
  console.error("Usage: node scripts/build_design_doc.mjs <design-evidence.json>");
  process.exit(1);
}

if (!inputPath) usage();

let data;
try {
  data = JSON.parse(readFileSync(inputPath, "utf8"));
} catch (error) {
  console.error(`Could not read JSON file: ${error.message}`);
  process.exit(1);
}

const value = (key, fallback = "待补充") => {
  const raw = data[key];
  if (raw === undefined || raw === null || raw === "") return fallback;
  if (Array.isArray(raw)) return raw.length ? raw.join("；") : fallback;
  return String(raw);
};

const cell = (raw) => {
  if (raw === undefined || raw === null || raw === "") return "";
  return String(raw).replace(/\|/g, "\\|").replace(/\r?\n/g, "<br>");
};

const rows = (items, columns) => {
  if (!Array.isArray(items) || items.length === 0) {
    return `| ${columns.map(() => "待补充").join(" | ")} |`;
  }
  return items.map((item) => `| ${columns.map((key) => cell(item[key])).join(" | ")} |`).join("\n");
};

const report = `# 中医药文创设计文档

## 1. 项目定位

- 设计主题：${value("theme")}
- 输入类型：${value("inputType")}
- 目标用户：${value("audience")}
- 应用载体：${value("carriers")}
- 设计风格：${value("style")}
- 核心卖点：${value("sellingPoint")}

## 2. 图像/需求观察

- 可见元素：${value("imageObservations")}
- 用户约束：${value("constraints")}
- 合理假设：${value("assumptions")}

## 3. 文化素材提取

| 素材来源 | 代表元素 | 文化含义 | 可视化潜力 |
| --- | --- | --- | --- |
${rows(data.materials, ["source", "element", "meaning", "visualPotential"])}

## 4. 创意素材库

| 类别 | 素材 | 视觉特征 | 情绪/故事 | 可用于 |
| --- | --- | --- | --- | --- |
${rows(data.creativeMaterials, ["category", "material", "visualFeature", "story", "usage"])}

## 5. 来源依据与可信度

| 素材 | 来源类型 | 可确认依据 | 可信度 | 设计使用方式 |
| --- | --- | --- | --- | --- |
${rows(data.evidenceTable ?? data.sourceConfidence, ["material", "sourceType", "evidence", "confidence", "designUsage"])}

## 6. 灵感方向矩阵

| 方向名称 | 文化主线 | 视觉关键词 | 适配载体 | 风险 |
| --- | --- | --- | --- | --- |
${rows(data.inspirationDirections, ["name", "cultureLine", "visualKeywords", "carriers", "risk"])}

## 7. 核心创意概念

- 概念名称：${value("conceptName")}
- 一句话创意：${value("concept")}
- 关键词：${value("keywords")}
- 情绪氛围：${value("mood")}

## 8. 符号与纹样转译

| 设计元素 | 来源依据 | 转译方式 | 使用位置 |
| --- | --- | --- | --- |
${rows(data.symbols, ["element", "source", "translation", "placement"])}

### 矢量纹样规格

| 项目 | 建议 |
| --- | --- |
${rows(data.patternSpecs, ["item", "recommendation"])}

## 9. 视觉系统建议

- 主色：${value("primaryColor")}
- 辅色：${value("secondaryColor")}
- 点缀色：${value("accentColor")}
- 字体/字形方向：${value("typography")}
- 构图方式：${value("composition")}
- 图形风格：${value("graphicStyle")}

## 10. 载体适配方案

| 载体 | 应用方式 | 工艺建议 | 注意事项 |
| --- | --- | --- | --- |
${rows(data.carrierPlans, ["carrier", "application", "craft", "notes"])}

## 11. 工艺与落地建议

- 印刷：${value("printing")}
- 刺绣/织造：${value("embroidery")}
- 压纹/烫金：${value("finishing")}
- 材质：${value("materialsSuggestion")}
- 成本控制：${value("costControl")}

## 12. 交付物清单

| 交付物 | 格式 | 用途 | 备注 |
| --- | --- | --- | --- |
${rows(data.deliverables, ["name", "format", "usage", "notes"])}

## 13. 延展故事与文案

- 系列名称：${value("seriesName")}
- 产品文案：${value("copy")}
- 包装短句：${value("packageLine")}
- 展示说明：${value("exhibitionText")}

## 14. 风险与边界说明

- 文化准确性：${value("cultureRisk")}
- 医疗合规：${value("medicalRisk")}
- 版权与图像来源：${value("copyrightRisk")}
- 用户误解风险：${value("misunderstandingRisk")}
- 禁止表达：${value("forbiddenClaims")}
`;

process.stdout.write(report);
