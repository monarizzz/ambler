// codex review の出力を、GitHub の PR レビューを作る API の入力にする。指摘は該当行へのコメントにする。
// base は API の項目ではなく、投稿するときに PR の宛先と比べるために入れる
// 使い方: node build-review.mjs <codex review の出力> <コミット> <比べた相手> <codex review のログ> <Codex のモデル一覧>（レビューした worktree の中で実行する）

import { execFileSync } from "node:child_process";
import { readFileSync, realpathSync } from "node:fs";
import { fileURLToPath } from "node:url";

const SIGNATURE = "🤖 Codex（ローカル）";
const BADGE_COLORS = { P0: "red", P1: "orange", P2: "yellow" };

// 指摘は「- [P2] 見出し — パス:開始-終了」の行と、その下の字下げした説明でできている
const parseResult = (text) => {
  const findings = [];
  const summaryLines = [];
  for (const line of text.split("\n")) {
    const heading = line.match(/^- \[(P\d)\] (.+?)(?: — (\S.*):(\d+)-(\d+))?$/);
    if (heading) {
      const [, level, title, path, start, end] = heading;
      findings.push({
        level,
        title,
        path,
        start: Number(start),
        end: Number(end),
        lines: [],
      });
    } else if (findings.length > 0) {
      findings.at(-1).lines.push(line.replace(/^ {2}/, ""));
    } else if (!/^(Full review comments|Review comment):$/.test(line)) {
      summaryLines.push(line);
    }
  }
  return { findings, summary: summaryLines.join("\n").trim() };
};

// 差分に出ている行が、何番目の差分のかたまりにあるかを調べる。キーは「パス:行」
const findHunks = (diff) => {
  const hunks = new Map();
  let path = null;
  let lineNumber = 0;
  let hunkIndex = 0;
  for (const line of diff.split("\n")) {
    const hunk = line.match(/^@@ -\S+ \+(\d+)/);
    if (line.startsWith("diff --git ")) {
      path = null;
      lineNumber = 0;
    } else if (hunk) {
      lineNumber = Number(hunk[1]);
      hunkIndex++;
    } else if (lineNumber === 0) {
      if (line.startsWith("+++ b/")) path = line.slice(6).replace(/\t$/, "");
    } else if (line.startsWith("+") || line.startsWith(" ")) {
      hunks.set(`${path}:${lineNumber}`, hunkIndex);
      lineNumber++;
    }
  }
  return hunks;
};

const formatFinding = ({ level, title, lines }) => {
  const badge = `![${level}](https://img.shields.io/badge/${level}-${BADGE_COLORS[level] ?? "lightgrey"}?style=flat)`;
  return `**<sub><sub>${badge}</sub></sub> ${title}**\n\n${lines.join("\n").trim()}`;
};

// ログの先頭に出るモデルとエフォートを書く。エフォートの none は指定なしのことで、モデルの既定値で動く
export const describeModel = (log, models) => {
  const model = log.match(/^model: (.+)$/m)?.[1];
  if (!model) return "不明";
  const effort = log.match(/^reasoning effort: (.+)$/m)?.[1];
  if (effort && effort !== "none") return `${model}（${effort}）`;
  const defaultEffort = models.find(
    ({ slug }) => slug === model,
  )?.default_reasoning_level;
  return `${model}（${defaultEffort ?? "既定"}）`;
};

// モデル一覧は Codex が手元に置くキャッシュなので、読めなくてもレビューは投稿する
const readModels = (path) => {
  try {
    return JSON.parse(readFileSync(path, "utf8")).models ?? [];
  } catch {
    return [];
  }
};

// 見えない文字を挟み、コメントで @claude や @codex が起動しないようにする
export const disableMentions = (text) =>
  text.replace(/@(?=claude|codex)/gi, "@\u200b");

// 指摘を、PR レビューを作る API の入力にする。Claude の自動レビュー（.github/scripts/）でも使う
export const formatReview = ({
  findings,
  summary,
  diff,
  sha,
  model,
  title,
  signature,
}) => {
  const hunks = findHunks(diff);

  const comments = [];
  const others = [];
  for (const finding of findings) {
    const { path, start, end } = finding;
    const hunk = hunks.get(`${path}:${end}`);
    if (hunk === undefined) {
      // 差分に出ていない行にはコメントできないので、本文に書く
      const range = start === end ? end : `${start}-${end}`;
      const place = path ? `\`${path}:${range}\`\n\n` : "";
      others.push(place + formatFinding(finding));
      continue;
    }
    // 複数行にコメントできるのは、差分の同じかたまりの中だけ。またがるときは、同じかたまりに入る行からにする
    let first = end;
    while (first > start && hunks.get(`${path}:${first - 1}`) === hunk) first--;
    comments.push({
      path,
      ...(first < end && { start_line: first, start_side: "RIGHT" }),
      line: end,
      side: "RIGHT",
      body: `${formatFinding(finding)}\n\n<sub>${signature}</sub>`,
    });
  }

  const body = [
    `### 💡 ${title}`,
    summary,
    `**コミット:** \`${sha.slice(0, 10)}\``,
    `**モデル:** ${model}`,
    ...others,
    signature,
  ].join("\n\n");
  return { commit_id: sha, event: "COMMENT", body, comments };
};

export const buildReview = ({ result, diff, sha, base, model }) => ({
  ...formatReview({
    ...parseResult(disableMentions(result)),
    diff,
    sha,
    model,
    title: "Codex のレビュー",
    signature: SIGNATURE,
  }),
  base,
});

// テストから読み込んだときは動かさない
if (realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [resultPath, sha, base, logPath, modelsPath] = process.argv.slice(2);
  const result = readFileSync(resultPath, "utf8");
  const diff = execFileSync(
    "git",
    ["-c", "core.quotePath=false", "diff", "--no-ext-diff", `${base}...${sha}`],
    { encoding: "utf8", maxBuffer: 1024 ** 3 },
  );
  const model = describeModel(
    readFileSync(logPath, "utf8"),
    readModels(modelsPath),
  );
  console.log(JSON.stringify(buildReview({ result, diff, sha, base, model })));
}
