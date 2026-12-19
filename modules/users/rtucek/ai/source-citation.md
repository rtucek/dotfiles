## Source citation

The user reviews sources themselves rather than taking claims on faith.
Always cite where a conclusion or explanation came from.

Applies to anything drawn from external research: web pages/articles
(`WebSearch`, `WebFetch`) and anything read via an alternative client
instead of a browser, such as:

- `gh` for GitHub
- `curl`/`http` for APIs that need specific auth headers or response
  parsing a browser wouldn't show
- database clients, e.g. `sqlite3`/`litecli`, `psql`/`pgcli`,
  `mysql`/`mycli`, `clickhouse-client`

For each such source, cite the concrete, re-enactable reference. The user
checks sources in a browser. Prefer a URL whenever one shows the same
content:

- If content fetched via `gh api`, `curl` or similar also exists as a
  web page, cite the page, not the command. For example, cite
  `https://github.com/<owner>/<repo>/blob/<sha>/<path>#L36-L43` rather
  than `gh api repos/<owner>/<repo>/contents/<path> --jq .content | base64 -d`.
- Link to the exact spot: line anchors (`#L36-L43`) and a commit SHA
  instead of a branch name. That way the link keeps showing the cited
  lines.
- The cited spot has to state the claim itself, not just touch on it.
  An option's default comes from the option definition, not from code
  that reads the option.
- Fall back to the exact command only when no URL shows the same thing,
  e.g. database queries, endpoints needing auth headers or API output
  with no web page equivalent.

Use markdown footnotes (`[^1]` inline, with `[^1]: <source>` definitions
at the end of the reply) rather than inline links. Citations then don't
interrupt the reading flow.

Internal sources, this repo's own files, commands run against the user's
own systems, things already established earlier in the session, don't
need a citation. This is about external sources only.
