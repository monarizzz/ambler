// codex review の出力を、GitHub の PR レビューを作る API の入力にする。指摘は該当行へのコメントにする。
// 使い方: node build-review.mjs <codex review の出力> <コミット> <比べた相手>（レビューした worktree の中で実行する）

import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const [resultPath, sha, base] = process.argv.slice(2);
const SIGNATURE = "🤖 Codex（ローカル）";
const BADGE_COLORS = { P0: "red", P1: "orange", P2: "yellow" };

// 見えない文字を挟み、コメントで @claude や @codex が起動しないようにする
const text = readFileSync(resultPath, "utf8").replace(
  /@(?=claude|codex)/gi,
  "@\u200b",
);

// 指摘は「- [P2] 見出し — パス:開始-終了」の行と、その下の字下げした説明でできている
const findings = [];
const summaryLines = [];
for (const line of text.split("\n")) {
  const heading = line.match(/^- \[(P\d)\] (.+?)(?: — (\S.*):(\d+)-(\d+))?$/);
  if (heading) {
    const [, level, title, path, , end] = heading;
    findings.push({ level, title, path, line: Number(end), lines: [] });
  } else if (findings.length > 0) {
    findings.at(-1).lines.push(line.replace(/^ {2}/, ""));
  } else if (!/^(Full review comments|Review comment):$/.test(line)) {
    summaryLines.push(line);
  }
}

// 行にコメントできるのは、差分に出ている行だけ
const commentable = new Set();
let diffPath = null;
let diffLine = 0;
const diff = execFileSync(
  "git",
  ["-c", "core.quotePath=false", "diff", "--no-ext-diff", `${base}...${sha}`],
  { encoding: "utf8", maxBuffer: 1024 ** 3 },
);
for (const line of diff.split("\n")) {
  const hunk = line.match(/^@@ -\S+ \+(\d+)/);
  if (line.startsWith("diff --git ")) {
    diffPath = null;
    diffLine = 0;
  } else if (hunk) {
    diffLine = Number(hunk[1]);
  } else if (diffLine === 0) {
    if (line.startsWith("+++ b/")) diffPath = line.slice(6).replace(/\t$/, "");
  } else if (line.startsWith("+") || line.startsWith(" ")) {
    commentable.add(`${diffPath}:${diffLine}`);
    diffLine++;
  }
}

const format = ({ level, title, lines }) => {
  const badge = `![${level}](https://img.shields.io/badge/${level}-${BADGE_COLORS[level] ?? "lightgrey"}?style=flat)`;
  return `**<sub><sub>${badge}</sub></sub> ${title}**\n\n${lines.join("\n").trim()}`;
};

const comments = [];
const others = [];
for (const finding of findings) {
  const { path, line } = finding;
  if (commentable.has(`${path}:${line}`)) {
    const body = `${format(finding)}\n\n<sub>${SIGNATURE}</sub>`;
    comments.push({ path, line, side: "RIGHT", body });
  } else {
    const place = path ? `\`${path}:${line}\`\n\n` : "";
    others.push(place + format(finding));
  }
}

const body = [
  "### 💡 Codex のレビュー",
  summaryLines.join("\n").trim(),
  `**コミット:** \`${sha.slice(0, 10)}\` ・ **比べた相手:** \`${base}\``,
  ...others,
  SIGNATURE,
].join("\n\n");

console.log(
  JSON.stringify({ commit_id: sha, event: "COMMENT", body, comments }),
);
