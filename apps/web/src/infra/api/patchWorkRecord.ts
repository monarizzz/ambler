import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";
import type { UpdateWorkRecordInput } from "@/infra/client";

const patchWorkRecord = async (id: string, input: UpdateWorkRecordInput) => {
  const response = await apiClient().api["work-records"][":id"].$patch({
    param: { id },
    json: input,
  });

  if (!response.ok) {
    throw await createApiError("作業記録の更新", response);
  }

  return response.json();
};

export default patchWorkRecord;
