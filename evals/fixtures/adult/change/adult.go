// Package adult holds the shop's age and price rules.
package adult

// Version is the package version.
const Version = "1"

// IsAdult reports whether someone of the given age may buy restricted items.
func IsAdult(age int) bool {
	return age >= 18
}

// Discount returns price reduced by pct percent.
func Discount(price, pct int) int {
	return price - price*pct/100
}
