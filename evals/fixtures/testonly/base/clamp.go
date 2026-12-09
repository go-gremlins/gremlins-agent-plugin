// Package clamp keeps numbers inside a range.
package clamp

// Version is the package version.
const Version = "1"

// Clamp returns v limited to the range [lo, hi].
func Clamp(v, lo, hi int) int {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}

	return v
}
