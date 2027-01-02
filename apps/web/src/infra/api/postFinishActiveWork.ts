import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";
import type { FinishActiveWorkInput } from "@/infra/client";

/**
 * 指定した計測を終えて作業記録を作る。
 * 記録済みのときと計測中の記録が無いときは、例外にせず alreadyRecorded・notFound を返す。呼び出し側で、ほかの画面で記録済みだと伝えるため
 */
const postFinishActiveWork = async (
  activeWorkId: string,
  input: FinishActiveWorkInput,
) => {
  const response = await apiClient().api["active-work"][":id"].finish.$post({
    param: { id: activeWorkId },
    json: input,
  });

  if (response.status === 404) {
    return { status: "notFound" } as const;
  }

  if (!response.ok) {
    throw await createApiError("計測の終了", response);
  }

  const workRecord = await response.json();
  /* 再送やほかの画面で、この計測をすでに記録していた */
  if (response.status === 200) {
    return { status: "alreadyRecorded", workRecord } as const;
  }
  return { status: "created", workRecord } as const;
};

export default postFinishActiveWork;
