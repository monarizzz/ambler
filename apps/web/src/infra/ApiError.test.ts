import { describe, expect, it } from "vitest";

import { ApiError, createApiError } from "./ApiError";

describe("createApiError", () => {
  it("エラーの形の返事から、操作の分かる文章と status・code・fields を持つ例外を作る", async () => {
    const fields = { ended_at: ["終了日時は開始日時より後にしてください"] };
    const error = await createApiError(
      "作業記録の作成",
      Response.json(
        {
          error: {
            code: "INVALID_TIME_RANGE",
            message: "入力内容に誤りがあります",
            fields,
          },
        },
        { status: 422 },
      ),
    );

    expect(error).toBeInstanceOf(ApiError);
    expect(error.message).toBe(
      "作業記録の作成に失敗しました (422 INVALID_TIME_RANGE: 入力内容に誤りがあります)",
    );
    expect(error).toMatchObject({
      status: 422,
      code: "INVALID_TIME_RANGE",
      fields,
    });
  });

  it.each([
    {
      case: "JSON でない",
      response: new Response("Internal Server Error", { status: 500 }),
    },
    {
      case: "エラーの形でない JSON の",
      response: Response.json({}, { status: 500 }),
    },
  ])("$case返事なら、status だけを持つ例外を作る", async ({ response }) => {
    const error = await createApiError("ラベルの取得", response);

    expect(error.message).toBe("ラベルの取得に失敗しました (500)");
    expect(error).toMatchObject({ status: 500, code: undefined, fields: {} });
  });
});
