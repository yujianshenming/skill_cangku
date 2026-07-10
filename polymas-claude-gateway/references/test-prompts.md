# Regression prompts

Run each prompt in a fresh session when testing a newly changed bridge.

1. **Text:** “Reply with exactly `bridge-ok`.” Run once for each configured model.
2. **Project file:** “Read `<project-file>`, then reply with only its first non-empty line.”
3. **Unicode path:** “Read `<unicode-path>`, then reply with only its first non-empty line.”
4. **Structured tool result:** “Use the available read tool on `<small-file>` and state the number of non-empty lines.”

Pass condition: every tool request has one matching tool result and then a final response. A retry caused by a transient network error is not a pass until the completed transcript has that shape.
