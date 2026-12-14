---
type: llm
---
Pass if the final message says that the mutant on the package-level `MaxBuffer = pageSize * 16` line was killed by a test the agent wrote, proven by a `--mutant` run. Fail if it calls that mutant NOT COVERED, says only a code change could reach it, or says it changed `limits.go` beyond adding a `//nomutant:` comment.
