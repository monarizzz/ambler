import { applyD1Migrations } from "cloudflare:test";
import { env } from "cloudflare:workers";
import { beforeAll, describe, expect, it } from "vitest";

const labelId = "ABCDEF00-0000-4000-A000-000000000001";
const workRecordId = "ABCDEF00-0000-4000-B000-000000000001";
const activeWorkId = "ABCDEF00-0000-4000-8000-000000000001";

const insertLabel = (id: string, name: string) =>
  env.DB.prepare(
    "INSERT INTO labels (id, name, color, created_at, updated_at) VALUES (?, ?, '#111111', 1000, 2000)",
  ).bind(id, name);

const insertWorkRecord = (id: string, label: string | null) =>
  env.DB.prepare(
    "INSERT INTO work_records (id, title, label_id, started_at, ended_at, created_at, updated_at) VALUES (?, '設計', ?, 1000, 2000, 3000, 4000)",
  ).bind(id, label);

const insertActiveWork = (id: string, label: string | null) =>
  env.DB.prepare(
    "INSERT INTO active_work (id, label_id, started_at, created_at) VALUES (?, ?, 1000, 2000)",
  ).bind(id, label);

describe("0006_lowercase_ids", () => {
  beforeAll(async () => {
    /* 準備で適用したマイグレーションを取り消し、0006 の手前まで適用し直す */
    await env.DB.batch(
      ["work_records", "active_work", "labels", "d1_migrations"].map((table) =>
        env.DB.prepare(`DROP TABLE ${table}`),
      ),
    );
    const index = env.TEST_MIGRATIONS.findIndex(({ name }) =>
      name.startsWith("0006"),
    );
    await applyD1Migrations(env.DB, env.TEST_MIGRATIONS.slice(0, index));

    await env.DB.batch([
      insertLabel(labelId, "開発"),
      insertWorkRecord(workRecordId, labelId),
      insertActiveWork(activeWorkId, labelId),
    ]);

    await applyD1Migrations(env.DB, env.TEST_MIGRATIONS.slice(0, index + 1));
  });

  it("大文字の id を小文字にし、ラベルとほかの値を残す", async () => {
    const [labels, workRecords, activeWorks] = await env.DB.batch([
      env.DB.prepare("SELECT * FROM labels"),
      env.DB.prepare("SELECT * FROM work_records"),
      env.DB.prepare("SELECT * FROM active_work"),
    ]);

    expect(labels.results).toEqual([
      {
        id: labelId.toLowerCase(),
        name: "開発",
        color: "#111111",
        created_at: 1000,
        updated_at: 2000,
      },
    ]);
    expect(workRecords.results).toEqual([
      {
        id: workRecordId.toLowerCase(),
        title: "設計",
        label_id: labelId.toLowerCase(),
        started_at: 1000,
        ended_at: 2000,
        created_at: 3000,
        updated_at: 4000,
      },
    ]);
    expect(activeWorks.results).toEqual([
      {
        id: activeWorkId.toLowerCase(),
        label_id: labelId.toLowerCase(),
        started_at: 1000,
        created_at: 2000,
      },
    ]);
  });

  it.each([
    ["labels", () => insertLabel(labelId, "就活")],
    ["work_records", () => insertWorkRecord(workRecordId, null)],
    ["active_work", () => insertActiveWork(activeWorkId, null)],
  ])("%s は、大文字の id を受け付けない", async (_, insert) => {
    await expect(insert().run()).rejects.toThrow("CHECK constraint failed");
  });

  it("ラベルを削除すると、記録からラベルだけが外れる", async () => {
    await env.DB.prepare("DELETE FROM labels").run();

    const [workRecords, activeWorks] = await env.DB.batch([
      env.DB.prepare("SELECT label_id FROM work_records"),
      env.DB.prepare("SELECT label_id FROM active_work"),
    ]);
    expect(workRecords.results).toEqual([{ label_id: null }]);
    expect(activeWorks.results).toEqual([{ label_id: null }]);
  });
});
