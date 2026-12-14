package limits

import "testing"

func TestPages(t *testing.T) {
	cases := map[int]int{0: 0, 1: 1, 4096: 1, 4097: 2}
	for n, want := range cases {
		if got := Pages(n); got != want {
			t.Errorf("Pages(%d) = %d, want %d", n, got, want)
		}
	}
}
