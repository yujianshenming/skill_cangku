#!/usr/bin/env node

import { readFileSync } from "node:fs";

const inputPath = process.argv[2];

function usage() {
  console.error("Usage: node scripts/build_report.mjs <evidence.json>");
  process.exit(1);
}

if (!inputPath) {
  usage();
}

let data;
try {
  data = JSON.parse(readFileSync(inputPath, "utf8"));
} catch (error) {
  console.error(`Could not read JSON evidence file: ${error.message}`);
  process.exit(1);
}

const value = (key, fallback = "待补充") => {
  const raw = data[key];
  if (raw === undefined || raw === null || raw === "") return fallback;
  if (Array.isArray(raw)) return raw.length ? raw.join("；") : fallback;
  return String(raw);
};

const rows = Array.isArray(data.features) ? data.features : [];
const comparisons = Array.isArray(data.comparisons) ? data.comparisons : [];

const featureRows = rows.length
  ? rows.map((item) => `| ${item.item ?? ""} | ${item.observed ?? ""} | ${item.meaning ?? ""} |`).join("\n")
  : "| 形态 | 待补充 | 待补充 |\n| 表面/颜色 | 待补充 | 待补充 |\n| 断面/质地 | 待补充 | 待补充 |";

const comparisonRows = comparisons.length
  ? comparisons.map((item) => `| ${item.name ?? ""} | ${item.similarity ?? ""} | ${item.difference ?? ""} | ${item.tendency ?? ""} |`).join("\n")
  : "| 待补充 | 待补充 | 待补充 | 待补充 |";

const report = `# 中药鉴别报告

## 1. 基本信息

- 样品类型：${value("sampleType")}
- 用户标称名称：${value("claimedName")}
- 图片/描述来源：${value("source")}
- 可见证据完整度：${value("evidenceCompleteness")}

## 2. 鉴别结论

- 初步结论：${value("conclusion")}
- 置信度：${value("confidence")}
- 是否支持标称名称：${value("supportsClaim")}
- 主要限制：${value("limitations")}

## 3. 关键特征分析

| 观察项目 | 图片/描述所见 | 鉴别意义 |
| --- | --- | --- |
${featureRows}

## 4. 相似药材或伪品对比

| 对比对象 | 相似点 | 关键差异 | 当前样品倾向 |
| --- | --- | --- | --- |
${comparisonRows}

## 5. 真伪与质量风险

- 真伪风险：${value("authenticityRisk")}
- 质量风险：${value("qualityRisk")}
- 需要警惕的异常：${value("abnormalities")}

## 6. 建议补充验证

- 追加图片：${value("additionalPhotos")}
- 性状/显微：${value("morphologyOrMicroscopy")}
- 理化/TLC/HPLC：${value("chemicalTests")}
- DNA 或其他检测：${value("dnaOrOtherTests")}

## 7. 说明

本报告基于用户提供的图片和描述进行初步鉴别，不能替代药典法定检验、实验室检测或专业机构出具的结论。
`;

process.stdout.write(report);
