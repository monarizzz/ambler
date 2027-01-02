// 実行: pnpm test:hooks

import assert from "node:assert/strict";
import { describe, it } from "node:test";

import { buildReview, describeModel } from "./build-review.mjs";

// a.sh は 10〜13 行目と 50〜52 行目、b.sh は 1〜2 行目が差分に出ている
const DIFF = `diff --git a/a.sh b/a.sh
index 1111111..2222222 100644
--- a/a.sh
+++ b/a.sh
@@ -10,3 +10,4 @@ context
 ten
-old
+eleven
+twelve
 thirteen
@@ -49,2 +50,3 @@
 fifty
+fifty-one
 fifty-two
diff --git a/b.sh b/b.sh
new file mode 100644
--- /dev/null
+++ b/b.sh
@@ -0,0 +1,2 @@
+one
+two
`;

const build = (result) =>
  buildReview({
    result,
    diff: DIFF,
    sha: "0123456789abcdef",
    base: "origin/main",
    model: "gpt-x（high）",
  });

const finding = (place, body = "  説明") =>
  `総評\n\nFull review comments:\n\n- [P2] 見出し — ${place}\n${body}\n`;

describe("行へのコメント", () => {
  it("1 行の指摘は、その行に付ける", () => {
    const [comment] = build(finding("a.sh:11-11")).comments;
    assert.equal(comment.line, 11);
    assert.equal("start_line" in comment, false);
  });

  it("複数行の指摘は、範囲に付ける", () => {
    const [comment] = build(finding("a.sh:10-12")).comments;
    assert.equal(comment.start_line, 10);
    assert.equal(comment.start_side, "RIGHT");
    assert.equal(comment.line, 12);
  });

  it("差分のかたまりをまたぐ指摘は、終わりの行と同じかたまりの行だけに付ける", () => {
    const [comment] = build(finding("a.sh:12-51")).comments;
    assert.equal(comment.start_line, 50);
    assert.equal(comment.line, 51);
  });

  it("2 つ目のファイルの行にも付ける", () => {
    const [comment] = build(finding("b.sh:1-2")).comments;
    assert.equal(comment.path, "b.sh");
    assert.equal(comment.start_line, 1);
    assert.equal(comment.line, 2);
  });

  it("複数の指摘を、それぞれの行に付ける", () => {
    const { comments } = build(
      `${finding("a.sh:11-11")}\n- [P1] 別の見出し — b.sh:2-2\n  別の説明\n`,
    );
    assert.deepEqual(
      comments.map(({ path, line }) => [path, line]),
      [
        ["a.sh", 11],
        ["b.sh", 2],
      ],
    );
    assert.doesNotMatch(comments[0].body, /別の/);
  });
});

describe("本文", () => {
  it("差分に出ていない行への指摘は、場所を添えて本文に書く", () => {
    const { body, comments } = build(finding("a.sh:20-22"));
    assert.deepEqual(comments, []);
    assert.match(body, /`a\.sh:20-22`/);
    assert.match(body, /見出し/);
  });

  it("場所の無い指摘は、本文に書く", () => {
    const { body, comments } = build("総評\n\n- [P3] 場所なし\n  説明\n");
    assert.deepEqual(comments, []);
    assert.match(body, /場所なし/);
  });

  it("指摘が無ければ、総評だけを書く", () => {
    const { body, comments } = build("問題はありません。\n");
    assert.deepEqual(comments, []);
    assert.match(body, /問題はありません。/);
  });
});

describe("モデルとエフォート", () => {
  const MODELS = [{ slug: "gpt-x", default_reasoning_level: "medium" }];
  const log = (effort) =>
    `--------\nmodel: gpt-x\nprovider: openai\nreasoning effort: ${effort}\n--------\n`;

  it("本文に書く", () => {
    const { body } = build("問題はありません。\n");
    assert.match(body, /\*\*モデル:\*\* gpt-x（high）/);
  });

  it("エフォートの指定があれば、その値を書く", () => {
    assert.equal(describeModel(log("high"), MODELS), "gpt-x（high）");
  });

  it("エフォートの指定が無ければ、モデルの既定値を書く", () => {
    assert.equal(describeModel(log("none"), MODELS), "gpt-x（medium）");
  });

  it("既定値が分からなければ、既定とだけ書く", () => {
    assert.equal(describeModel(log("none"), []), "gpt-x（既定）");
  });

  it("ログにモデルが無ければ、不明と書く", () => {
    assert.equal(describeModel("", MODELS), "不明");
  });
});

describe("説明の書式", () => {
  it("段落・リスト・コードブロックの改行と字下げを残す", () => {
    const description =
      "1 段落目\n\n2 段落目\n\n- 項目\n  - 子の項目\n\n```js\nif (a) {\n  b();\n}\n```";
    const indented = description.replace(/^(?=.)/gm, "  ");
    const [comment] = build(finding("a.sh:11-11", indented)).comments;
    assert.ok(comment.body.includes(`\n\n${description}\n\n`));
  });

  it("@claude と @codex が起動しないようにし、ほかの @ は変えない", () => {
    const [comment] = build(
      finding("a.sh:11-11", "  @claude @codex `@/libs/date`"),
    ).comments;
    assert.doesNotMatch(comment.body, /@(claude|codex)/);
    assert.match(comment.body, /@\/libs\/date/);
  });
});
