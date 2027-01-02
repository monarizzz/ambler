import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";

const deleteWorkRecord = async (id: string) => {
  const response = await apiClient().api["work-records"][":id"].$delete({
    param: { id },
  });

  if (!response.ok) {
    throw await createApiError("作業記録の削除", response);
  }
};

export default deleteWorkRecord;
