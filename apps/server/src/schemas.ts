import { z } from "zod";

/** パスの id。形式は確かめず、形式の違う id も存在しない id と同じく扱う。UUID は小文字に揃える */
export const idParamSchema = z.object({ id: z.string().toLowerCase() });
