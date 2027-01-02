import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";
import type { CreateWorkRecordInput } from "@/infra/client";

/** 同じ id の作業記録がすでにあるときは、作らずに alreadyCreated とその作業記録を返す */
const postWorkRecord = async (input: CreateWorkRecordInput) => {
  const response = await apiClient().api["work-records"].$post({
    json: input,
  });

  if (!response.ok) {
    throw await createApiError("作業記録の作成", response);
  }

  const workRecord = await response.json();
  /* 前に送ったリクエストが届いていた */
  if (response.status === 200) {
    return { status: "alreadyCreated", workRecord } as const;
  }
  return { status: "created", workRecord } as const;
};

export default postWorkRecord;
