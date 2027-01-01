import { z } from "@hono/zod-openapi";

import {
  attachedLabelSchema,
  isLabelNotFoundSchema,
} from "../labels/labels.schemas";
import { dateTime } from "../workRecords/workRecords.schemas";

/** id はクライアントが作る。再送でも同じ id を送れば、計測中の記録は 1 件しかできない */
export const startActiveWorkSchema = z.strictObject(
  {
    id: z
      .uuid({
        error: (issue) =>
          issue.input === undefined
            ? "ID は必須です"
            : "ID は UUID で指定してください",
      })
      .toLowerCase(),
    /** 開始を押した時刻。遅れて届いてもずれないよう、クライアントが決める */
    started_at: dateTime("開始日時"),
    label_id: z
      .string({ error: "ラベル ID は文字列で指定してください" })
      .toLowerCase()
      .nullable()
      .optional()
      .transform((value) => value || null),
  },
  {
    error: (issue) =>
      issue.code === "unrecognized_keys"
        ? "この項目は指定できません"
        : "リクエストボディはオブジェクトで指定してください",
  },
);

export type StartActiveWorkInput = z.infer<typeof startActiveWorkSchema>;

export const activeWorkSchema = z
  .object({
    id: z.string(),
    started_at: z.iso.datetime(),
    label: attachedLabelSchema,
  })
  .openapi("ActiveWork");

/** 開始したときのレスポンス */
export const startedActiveWorkSchema = z
  .object({
    ...activeWorkSchema.shape,
    is_label_not_found: isLabelNotFoundSchema,
  })
  .openapi("StartedActiveWork");
