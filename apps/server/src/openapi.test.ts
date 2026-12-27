import { env } from "cloudflare:workers";
import { describe, expect, it } from "vitest";

import app from "./index";
import { openAPIObjectConfig } from "./openapi";
import { accessHeaders } from "../test/accessJwt";

const enabledEnv = { ...env, IS_API_DOC_ENABLED: "true" as const };

describe("IS_API_DOC_ENABLED が true のとき", () => {
  it("/api/openapi.json で OpenAPI を返す", async () => {
    const res = await app.request(
      "/api/openapi.json",
      { headers: accessHeaders },
      enabledEnv,
    );

    expect(res.status).toBe(200);
    const document = (await res.json()) as {
      openapi: string;
      paths: Record<string, unknown>;
    };
    expect(document.openapi).toBe("3.1.0");
    expect(Object.keys(document.paths)).toEqual(
      expect.arrayContaining([
        "/api/work-records",
        "/api/labels",
        "/api/active-work",
      ]),
    );
  });

  it("すべての API に、重ならない operationId がある", () => {
    const { paths } = app.getOpenAPI31Document(openAPIObjectConfig);
    const operationIds = Object.values(paths ?? {}).flatMap((path) =>
      Object.values(path).map(
        (operation: { operationId?: string }) => operation.operationId,
      ),
    );

    expect(operationIds).not.toHaveLength(0);
    expect(operationIds).not.toContain(undefined);
    expect(new Set(operationIds).size).toBe(operationIds.length);
  });

  it("共通の型に名前がある", () => {
    const { components } = app.getOpenAPI31Document(openAPIObjectConfig);

    expect(Object.keys(components?.schemas ?? {}).sort()).toEqual([
      "ActiveWork",
      "CreatedLabel",
      "ErrorResponse",
      "Label",
      "SavedWorkRecord",
      "StartedActiveWork",
      "WorkRecord",
    ]);
  });

  it.each(["WorkRecord", "SavedWorkRecord", "ActiveWork", "StartedActiveWork"])(
    "%s の label は、null を許す Label を参照する",
    (name) => {
      const { components } = app.getOpenAPI31Document(openAPIObjectConfig);

      expect(components?.schemas?.Label).toMatchObject({
        type: ["object", "null"],
      });
      expect(components?.schemas?.[name]).toHaveProperty("properties.label", {
        $ref: "#/components/schemas/Label",
      });
    },
  );

  it("/api/doc で、/api/openapi.json を読む画面の HTML を返す", async () => {
    const res = await app.request(
      "/api/doc",
      { headers: accessHeaders },
      enabledEnv,
    );

    expect(res.status).toBe(200);
    expect(res.headers.get("Content-Type")).toMatch(/^text\/html/);
    expect(await res.text()).toContain("/api/openapi.json");
  });

  it.each(["/api/openapi.json", "/api/doc"])(
    "Access の JWT が無ければ %s で 401 を返す",
    async (path) => {
      const res = await app.request(path, {}, enabledEnv);

      expect(res.status).toBe(401);
    },
  );
});

describe("IS_API_DOC_ENABLED が無いとき", () => {
  it.each(["/api/openapi.json", "/api/doc"])(
    "%s で 404 を返す",
    async (path) => {
      const res = await app.request(path, { headers: accessHeaders }, env);

      expect(res.status).toBe(404);
    },
  );
});
