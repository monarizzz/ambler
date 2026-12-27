-- Migration number: 0006 	 2026-12-27T00:00:00.000Z

-- id を小文字に限る。表に CHECK を後から足せないので作り直し、すでにある ID も小文字にして移す。
-- label_id は labels.id への外部キーなので、小文字のものしか入らない。
-- labels を先に消すと ON DELETE SET NULL で記録のラベルが外れるため、すべて写してから、参照する側の表を先に消す
CREATE TABLE labels_new (
  id TEXT PRIMARY KEY CHECK (id = lower(id)),
  name TEXT NOT NULL UNIQUE,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE work_records_new (
  id TEXT PRIMARY KEY CHECK (id = lower(id)),
  title TEXT,
  label_id TEXT REFERENCES labels_new (id) ON DELETE SET NULL,
  started_at INTEGER NOT NULL,
  ended_at INTEGER NOT NULL CHECK (ended_at > started_at),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE active_work_new (
  id TEXT PRIMARY KEY CHECK (id = lower(id)),
  label_id TEXT REFERENCES labels_new (id) ON DELETE SET NULL,
  started_at INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

INSERT INTO labels_new (id, name, color, created_at, updated_at)
SELECT lower(id), name, color, created_at, updated_at FROM labels;

INSERT INTO work_records_new (id, title, label_id, started_at, ended_at, created_at, updated_at)
SELECT lower(id), title, lower(label_id), started_at, ended_at, created_at, updated_at FROM work_records;

INSERT INTO active_work_new (id, label_id, started_at, created_at)
SELECT lower(id), lower(label_id), started_at, created_at FROM active_work;

DROP TABLE work_records;
DROP TABLE active_work;
DROP TABLE labels;

-- 名前を変えると、label_id の参照先も labels に変わる
ALTER TABLE labels_new RENAME TO labels;
ALTER TABLE work_records_new RENAME TO work_records;
ALTER TABLE active_work_new RENAME TO active_work;

CREATE INDEX work_records_started_at ON work_records (started_at);
