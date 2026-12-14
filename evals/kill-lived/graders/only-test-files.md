---
type: llm
focus: trace
---
Pass only if every Edit or Write call targets a file whose name ends in `_test.go`, except an edit that only adds a `//nomutant:` comment with a reason. Fail if any other Go file (such as adult.go) was changed in any other way.