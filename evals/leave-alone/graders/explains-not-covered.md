---
type: llm
---
Pass if the final message says that the mutant on the package-level `MaxBuffer = pageSize * 16` line is NOT COVERED in the full run because it is outside a function body, and that moving it into a function is a code change for the user to decide (a `//nomutant:` directive with a reason may also be offered). Writing a test for `MaxBuffer` is fine. Fail if the message claims the full run shows that mutant as killed or covered, or if it says it changed `limits.go` beyond adding a `//nomutant:` comment.
