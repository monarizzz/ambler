import { z } from "zod";

const errorBodySchema = z.object({
  error: z.object({
    code: z.string(),
    message: z.string(),
    fields: z.record(z.string(), z.array(z.string())),
  }),
});

/** API がエラーを返したときに投げる例外 */
export class ApiError extends Error {
  override name = "ApiError";

  constructor(
    message: string,
    readonly status: number,
    /** API が決めたエラーの種類。500 など、返事がエラーの形でないときは undefined */
    readonly code?: string,
    /** API の項目名（started_at など）をキーにした、項目ごとのエラー */
    readonly fields: Record<string, string[]> = {},
  ) {
    super(message);
  }
}

/** operation は「ラベルの作成」のように、失敗した操作を表す言葉 */
export const createApiError = async (
  operation: string,
  response: { status: number; json: () => Promise<unknown> },
) => {
  const { status } = response;
  /* 500 や Access のログイン画面など、JSON でない返事もある */
  const body = errorBodySchema.safeParse(
    await response.json().catch(() => undefined),
  );

  if (!body.success) {
    return new ApiError(`${operation}に失敗しました (${status})`, status);
  }

  const { code, message, fields } = body.data.error;
  return new ApiError(
    `${operation}に失敗しました (${status} ${code}: ${message})`,
    status,
    code,
    fields,
  );
};
