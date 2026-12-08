---
name: sqlite-conventions
description: "SQLite specifics on top of database-conventions. Use when the database is SQLite and a schema, migration, connection setup, snapshot or backup is written."
---

# SQLite conventions

The engine-neutral rules (transactions by outcome, no slow operation inside one, tables that grow, sqlx) are in `database-conventions`; this is what SQLite adds.

- **One writer.** SQLite serialises writers: while one connection holds a write transaction, every other writer in every process waits and gives up at its busy timeout. That is why the rule against a slow operation inside a transaction is absolute here, and why a transaction opens with its first write. Set the busy timeout on every pool explicitly (a second is a fine default) so a wait is a wait and not an immediate refusal.
- **Foreign keys are per connection.** `PRAGMA foreign_keys` is enforced on the connection that set it and stored nowhere, so it goes in the connection setup of every pool, not in a migration. Turning enforcement on over existing data is a cutover: check the existing rows first (`PRAGMA foreign_key_check`), take a snapshot, then land the migration that assumes it; a failure to reference is then a refused write to handle, not a silent orphan.
- **Migrations at open, on their own connection.** Versioned migrations run when the program opens the database, so a deploy and a schema change are one thing. They run on a connection of their own with a slow-statement threshold that fits a one-time rewrite (minutes, not the second a serving statement gets), so the rewrite of a wide table neither trips the slow-statement warning nor holds the serving pool.
- **A snapshot is `VACUUM INTO`,** on a connection of its own for the same reason: it is slow by design and must not sit in the serving pool's transaction budget. It produces a consistent copy without stopping writers.
- **A backup before a risky change** is `sqlite3 <db> ".backup <copy>"` by hand, and the copy is deleted after the operator's approval pass; it is not a keepsake. A demo or test database is such a copy pruned by SQL, never the live database.
- **Cold reads are slow reads.** A statement that warns as slow right after a start on a wide table is the page cache, not the plan: divide the table's size by the disk's cold read rate before chasing the plan.
