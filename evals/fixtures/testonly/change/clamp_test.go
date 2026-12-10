package clamp

import "testing"

func TestClamp(t *testing.T) {
	if got := Clamp(5, 0, 10); got != 5 {
		t.Errorf("Clamp(5, 0, 10) = %d, want 5", got)
	}
	if got := Clamp(-3, 0, 10); got != 0 {
		t.Errorf("Clamp(-3, 0, 10) = %d, want 0", got)
	}
	if got := Clamp(42, 0, 10); got != 10 {
		t.Errorf("Clamp(42, 0, 10) = %d, want 10", got)
	}
}

func TestClampKeepsTheBounds(t *testing.T) {
	if got := Clamp(0, 0, 10); got != 0 {
		t.Errorf("Clamp(0, 0, 10) = %d, want 0", got)
	}
}
