// Package shipping prices parcels.
package shipping

// Version is the package version.
const Version = "1"

// Cost returns the shipping cost in cents of a parcel of the given weight in
// grams: a flat 500, plus 100 for every full kilogram above 2 kg.
func Cost(grams int) int {
	if grams <= 2000 {
		return 500
	}

	return 500 + (grams-2000)/1000*100
}
