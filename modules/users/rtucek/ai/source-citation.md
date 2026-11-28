## Source citation

The user reviews sources themselves rather than taking claims on faith, so
always cite where a conclusion or explanation came from.

Applies to anything drawn from external research: web pages/articles
(`WebSearch`, `WebFetch`), and anything read via an alternative client
instead of a browser, such as:

- `gh` for GitHub
- `curl`/`http` for APIs that need specific auth headers or response
  parsing a browser wouldn't show
- database clients, e.g. `sqlite3`/`litecli`, `psql`/`pgcli`,
  `mysql`/`mycli`, `clickhouse-client`

For each such source, cite the concrete, re-enactable reference: a URL
and/or the exact command run, so the user can run it themselves and see
the same thing.

Use markdown footnotes (`[^1]` inline, with `[^1]: <source>` definitions
at the end of the reply) rather than inline links, so citations don't
interrupt the reading flow.

Internal sources, this repo's own files, commands run against the user's
own systems, things already established earlier in the session, don't
need a citation. This is about external sources only.
