// Package limits sizes buffers.
package limits

// Version is the package version.
const Version = "1"

var pageSize = 4096

// MaxBuffer is the largest buffer the package hands out.
var MaxBuffer = pageSize * 16

// Pages returns how many pages n bytes take, rounding up.
func Pages(n int) int {
	return (n + pageSize - 1) / pageSize
}
