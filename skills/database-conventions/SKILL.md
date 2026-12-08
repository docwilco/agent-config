---
name: database-conventions
description: "Database conventions for any engine. Use before writing or editing SQL, a migration, a schema, or a query macro; SQLite specifics are in sqlite-conventions."
---

# Database conventions

## Transactions by outcome

Every SQL statement is considered for a transaction together with the other statements that record the same **outcome**, whichever functions they sit in, and the default is yes: they go in one transaction, so neither a reader nor a crash ever sees half of an outcome. An outcome is whatever succeeds or fails as a whole: one item through one processing step, one order placed, one import.

Leaving a statement out of a transaction needs a reason, given in a comment at the statement: it is independent of the others and idempotent, or a slow operation sits between them.

A helper that writes takes its caller's transaction rather than the pool, so it can join one. A helper that takes the pool is a statement on its own, and a comment on it says why.

No transaction stays open across a **slow operation**: a network call, a subprocess, a file parse, a large read or a long computation. Other writers wait on an open transaction and give up at their timeout (sqlite-conventions says why this is absolute there). Statements of the same outcome must share a transaction; statements of different outcomes may, when nothing slow sits between them: a hundred rows from one batch go in together.

Work around a slow operation is two transactions: before it, everything already known, including that the operation is about to run when a later pass needs to know; after it, everything it returned. The state between the two is one a crash can leave, so the next pass must be able to read it and finish, redo, or recognise the operation as done.

A connection taken from the pool goes back before a slow operation too, transaction or none: a connection bound to a variable lives to the end of its scope, and one that idles through a network call is one the pool cannot give out, so as many requests in parallel as the pool has connections stall every other until the acquire timeout. Scope a connection to the statements that use it (a block, or an acquire inside the call's argument), and acquire again after the slow operation.

A thread or task holds one connection from a pool at a time, an open transaction counting as its connection. A second acquire while the first is held is a deadlock in waiting: as many tasks in parallel as the pool has connections each hold one and wait for another that only a waiting task can free, until the acquire timeout. Every call that takes the pool is an acquire (`pool.begin()`, a helper handed the pool): before it, the held connection goes back, or the call takes the held connection instead. One request at a time never shows it; the test that does runs more tasks in parallel than the pool has connections.

A read that decides a write belongs to the same consideration. Make the pair one statement where SQL allows (`INSERT … ON CONFLICT`, `UPDATE … WHERE`, `RETURNING`); otherwise the transaction's first statement is a write, because one that starts with a read can fail the moment another writer commits.

## Pools

A pool's acquire timeout is set by name where the pool is built, never left at the driver's default (sqlx: 30 s). It is how long a request waits for a free connection before it fails, and with sqlx also how long a start against an unreachable database takes to give up, since a refused connect is retried until the timeout runs out. For a server that answers people, 10 s: a visitor who has waited that long is gone. A test that waits the timeout out (a start against an unreachable database, a pool held empty) builds its pool with about 3 s, so the timeout is a parameter of whatever builds the pool, not a constant inside it.

## Tables that grow

No statement on a table that grows for the whole retention period (a job log, a request log, an audit trail) may read the whole table: it is fast today and a scan in a year. Every read is an index probe bounded by a key or a time; a partial index carries its condition into the query text, or the planner cannot use it. The guard worth having is a test that plans every statement literal that names such a table and fails on a `SCAN` step or a correlated subquery; it sees literals only, so a statement built at run time is checked by hand.

## sqlx

The `query!` macros compile against committed offline data in `.sqlx/` when `DATABASE_URL` is unset, so fmt, clippy, test and docs need no database. The data goes stale the moment a query or the schema changes, and `cargo check` then fails asking for `DATABASE_URL` or `cargo sqlx prepare`.

- **Iterate online.** While a query is in flux, run cargo with `DATABASE_URL` pointing at the scratch database the prepare script leaves under the target directory (`sqlite://$target/sqlx/schema.db`; make it with `sqlx database create` and `sqlx migrate run --source migrations` when absent). New queries then compile at once.
- **Prepare once at the end.** Run [`templates/sqlx-prepare.sh`](templates/sqlx-prepare.sh) (placed as `scripts/sqlx-prepare.sh`) when the queries are final: it rebuilds the scratch database from `migrations/` and rewrites `.sqlx/`; old query files show as deleted and new ones as untracked, stage both (`git add -A .sqlx`). It is a full workspace check, minutes, too slow for a red-green loop. The script puts back the mtimes `cargo sqlx prepare` sets to now on every target's source file, and runs the prepare's check in a target directory of its own, since the touch also reaches each `build.rs` and the check reruns the build script before the mtimes come back; a bare `cargo sqlx prepare` does neither, and the next build (the hook's clippy, test and doc stages) compiles the whole workspace again.
- **The sqlx stage.** `scripts/checks.sh` gains a stage, `stage_sqlx() { scripts/sqlx-prepare.sh --check; }`, in the `all` list, and CI gains a `Query cache` job that installs sqlx-cli at the version Cargo.lock resolved for sqlx (`cargo install sqlx-cli --version <it> --locked`, the line the script prints) and runs it; the script refuses a `sqlx` or a `cargo-sqlx` at any other version. The Dockerfile builds with `SQLX_OFFLINE=true`.
- **Partial indexes and `RETURNING id`.** sqlx cannot see through the condition an `INSERT` evaluates for a partial index, so an `INSERT INTO t … RETURNING id` on a table with one types `id` as an `Option`. Write `RETURNING id AS "id!"`.
- **Two sessions, one scratch database.** The prepare script recreates the scratch database, which another session may be using; when the tree is shared, run `cargo sqlx prepare --workspace -- --workspace --all-targets` with `DATABASE_URL` on the existing scratch database instead, and stage only your own entries, told apart by the `query` text in each json. That bare prepare leaves every source's mtime at now, so the next build is a full one.
