import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";

const getLabels = async () => {
  const response = await apiClient().api.labels.$get();

  if (!response.ok) {
    throw await createApiError("ラベルの取得", response);
  }

  return response.json();
};

export default getLabels;
