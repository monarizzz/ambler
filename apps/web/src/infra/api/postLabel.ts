import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";
import type { CreateLabelInput } from "@/infra/client";

/** 同じ id のラベルが既にあるとき（再送）は、作ったときと同じくそのラベルを返す。同名のラベルが既にあるときは例外にせず conflict を返す。呼び出し側で既存のラベルを選ぶため */
const postLabel = async (input: CreateLabelInput) => {
  const response = await apiClient().api.labels.$post({ json: input });

  if (response.status === 409) {
    return { status: "conflict" } as const;
  }

  if (!response.ok) {
    throw await createApiError("ラベルの作成", response);
  }

  const { id, name, color } = await response.json();
  return { status: "created", label: { id, name, color } } as const;
};

export default postLabel;
