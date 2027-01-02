// Claude が返した指摘（JSON）を、GitHub の PR レビューを作る API の入力にする。見た目は手元の Codex のレビューにそろえる
// 使い方: node build-claude-review.mjs <Claude の出力> <差分> <コミット> <モデルとエフォート>

import { readFileSync, realpathSync } from "node:fs";
import { fileURLToPath } from "node:url";

import {
  disableMentions,
  formatReview,
} from "../../.githooks/build-review.mjs";

export const buildClaudeReview = ({ output, diff, sha, model }) => {
  const { summary, findings } = JSON.parse(disableMentions(output));
  return formatReview({
    findings: findings.map(({ description, ...finding }) => ({
      ...finding,
      lines: description.split("\n"),
    })),
    summary,
    diff,
    sha,
    model,
    title: "Claude のレビュー",
    signature: "🤖 Claude（自動）",
  });
};

// テストから読み込んだときは動かさない
if (realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [outputPath, diffPath, sha, model] = process.argv.slice(2);
  const output = readFileSync(outputPath, "utf8");
  const diff = readFileSync(diffPath, "utf8");
  console.log(JSON.stringify(buildClaudeReview({ output, diff, sha, model })));
}
