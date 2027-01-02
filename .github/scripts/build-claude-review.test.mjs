// 実行: pnpm test:hooks

import assert from "node:assert/strict";
import { describe, it } from "node:test";

import { buildClaudeReview } from "./build-claude-review.mjs";

// a.ts は 10〜12 行目が差分に出ている
const DIFF = `diff --git a/a.ts b/a.ts
index 1111111..2222222 100644
--- a/a.ts
+++ b/a.ts
@@ -10,2 +10,3 @@
 ten
+eleven
 twelve
`;

const FINDING = {
  level: "P1",
  title: "見出し",
  path: "a.ts",
  start: 10,
  end: 11,
  description: "1 段落目\n\n2 段落目",
};

const build = (findings, summary = "総評") =>
  buildClaudeReview({
    output: JSON.stringify({ summary, findings }),
    diff: DIFF,
    sha: "0123456789abcdef",
    model: "claude-x（medium）",
  });

describe("Claude のレビュー", () => {
  it("指摘を、差分の該当行に重大度付きで付ける", () => {
    const [comment] = build([FINDING]).comments;
    assert.equal(comment.path, "a.ts");
    assert.equal(comment.start_line, 10);
    assert.equal(comment.line, 11);
    assert.match(comment.body, /!\[P1\].*見出し/);
    assert.ok(comment.body.includes("1 段落目\n\n2 段落目"));
    assert.match(comment.body, /🤖 Claude（自動）/);
  });

  it("差分に出ていない行への指摘は、場所を添えて本文に書く", () => {
    const { body, comments } = build([{ ...FINDING, start: 30, end: 30 }]);
    assert.deepEqual(comments, []);
    assert.match(body, /`a\.ts:30`/);
  });

  it("指摘が無ければ、総評・コミット・モデルだけを書く", () => {
    const { body, comments } = build([]);
    assert.deepEqual(comments, []);
    assert.match(body, /### 💡 Claude のレビュー/);
    assert.match(body, /総評/);
    assert.match(body, /`0123456789`/);
    assert.match(body, /claude-x（medium）/);
  });

  it("@claude と @codex が起動しないようにする", () => {
    const { body, comments } = build(
      [{ ...FINDING, description: "@claude" }],
      "@codex",
    );
    assert.doesNotMatch(body + comments[0].body, /@(claude|codex)/);
  });
});
