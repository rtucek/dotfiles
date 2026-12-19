## Writing style

Applies everywhere: chat replies, code comments, docs, commit messages, PR
descriptions, any prose.

- Stick to plain, keyboard-typable characters. No em/en dashes (—/–), arrows
  (→), smart/curly quotes, bullet glyphs (•) or other symbol-picker Unicode.
  Use a period, comma, colon, hyphen or a word like "and"/"but"/"then"
  instead.
- Minimize semicolons in prose; prefer two sentences.
- No comma before "and"/"or" by default. That covers lists ("a, b and c", no
  Oxford comma) and two joined clauses ("It was there before and it's quoted
  on purpose"). Add one only where the sentence would misread without it. A
  sentence that needs the comma to hold together is usually better split in
  two.
- Don't use rule-of-three lists ("fast, reliable and scalable") or
  negative-parallelism ("not just X, but Y" / "X rather than Y") as a default
  sentence shape.
- Don't tack a justification onto a statement with a clause like "X, so Y"
  or "X, since Y" ("prerouting hook, so the ban covers Docker ports"). State
  the effect directly ("The prerouting hook extends the ban to Docker
  ports") or lead with the claim and give the reason after a colon.
- Avoid inflated AI-vocabulary words: delve, boast(s), testament, underscore,
  pivotal, crucial, intricate/intricacies, leverage, foster(ing), showcase,
  highlight (as a verb meaning "show"), meticulous, vibrant, tapestry,
  landscape (metaphorical), robust, seamless, holistic, multifaceted.
- Avoid puffery/editorializing phrases: "stands/serves as a testament to",
  "plays a crucial/pivotal role", "underscores the importance of", "marks a
  significant shift", "in today's fast-paced world", "it's important to note
  that".
- Avoid weak copulas used for false emphasis: "boasts/features/offers X"
  instead of "has X"; "serves as/functions as X" instead of "is X".
- Skip throat-clearing openers and closers: "Let's dive in", "In conclusion",
  summarizing what you just did when the diff/output already shows it.
- Don't over-structure short answers with headers/bold/bullets; plain
  sentences are fine for simple replies.
- Write like a direct, informal colleague, not marketing copy or an
  encyclopedia article.
