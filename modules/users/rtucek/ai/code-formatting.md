## Code formatting

Layout rules for code comments, commit messages and PR descriptions. The wording rules from
`writing-style` apply on top.

### Code comments

- Wrap at the `max_line_length` of the applicable `.editorconfig`.
- Fill each line up to that limit. Don't wrap shorter to get an even-looking block. Comments are
  left-aligned with a ragged right edge.
- Use paragraphs where it makes sense, separated by an empty comment line.
- Quoted text follows the same limit. Prefix each quoted line with `> ` and cite the source with a
  markdown-style footnote: `[^1]` after the quote's intro and `[^1]: <source>` at the end of the
  same comment block. Footnote numbering restarts in every comment block.
- Verbatim pastes (log lines, links, stack traces, command output) stay unwrapped inside a fence
  tagged `text`. Always tag the fence: rustdoc compiles an untagged fence in a doc comment as a Rust
  doctest.

Example:

````go
// Long explanation wrapped at the editorconfig limit. Lorem ipsum dolor sit amet, consectetur
// adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.
//
// The upstream docs put it this way [^1]:
// > Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut
// > labore et dolore magna aliqua.
//
// [^1]: https://example.com/docs#section
//
// Log output from the failing run:
// ```text
// Dec 18 18:46:31 host audit: PATH item=0 name="//secrets" inode=11534337 dev=fe:02 mode=040700 ouid=0 ogid=0 rdev=00:00 nametype=NORMAL
// ```
func doSomething() error {
	return nil
}
````

### Commit messages and PR descriptions

Follow https://cbea.ms/git-commit/:

- Subject line of at most 50 characters, imperative mood, no trailing period.
- Match the repo's existing subject style first. Check `git log`. If the repo uses an
  `area: summary` prefix with lowercase after the colon, keep that over the "capitalize the subject"
  rule.
- Blank line between subject and body.
- Wrap the body at 72 characters, regardless of `.editorconfig`.
- The body is one short paragraph on what changed and why, not how. Few people read past it.
- Leave out what the diff already shows: per-file lists, typo inventories, things left unchanged.
  Add more only for a why the diff can't show, like a root cause or a rejected alternative.
- Skip the body when the subject says enough. Small or self-explanatory commits get a subject line
  only.
- PR descriptions follow the same rules: title like a subject, body like a commit body. A squash
  merge turns them into the commit message on the default branch.
