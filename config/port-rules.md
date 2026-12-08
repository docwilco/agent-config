# Port rules

The registry, `config/ports.md`, is untracked and local to each machine.
It lists every fixed port an app binds on this machine's localhost, one
row each, so projects developed side by side never collide. A fixed port
is one a config or a command names: a dev server, a database, an
emulator, a static copy served for the operator. A port the OS picks
(`:0`, a test's `bind_free_port`) is not one.

Taking a port: the project's block if it has one, else the first block of
ten after the last in the table, starting at a round number. The row names
the project, what listens, and where the number is set, so the next reader
finds the setting without a grep.

A server's own well-known port, such as PostgreSQL's 5432, is shared by
every project that uses it: each project gets its own database, never its
own server.

Where the registry does not exist yet, create it with these columns:

| Port | Project | What | Where it is set |
|------|---------|------|-----------------|
