import { createApiError } from "@/infra/ApiError";
import { apiClient } from "@/infra/client";

/** from・to はエポックミリ秒。範囲と重なる記録を返す */
const getWorkRecords = async (from: number, to: number) => {
  const response = await apiClient().api["work-records"].$get({
    query: { from: String(from), to: String(to) },
  });

  if (!response.ok) {
    throw await createApiError("作業記録の取得", response);
  }

  return response.json();
};

export default getWorkRecords;
