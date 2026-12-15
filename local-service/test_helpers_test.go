package main

import (
	"net"
	"testing"
)

func mustTestAdminCIDRs(t *testing.T, values ...string) []*net.IPNet {
	t.Helper()
	return parseAdminCIDRsForTest(t, values...)
}

func mustTestAdminCIDRsPlan(t *testing.T, values ...string) []*net.IPNet {
	t.Helper()
	return parseAdminCIDRsForTest(t, values...)
}

func parseAdminCIDRsForTest(t *testing.T, values ...string) []*net.IPNet {
	t.Helper()
	result := make([]*net.IPNet, 0, len(values))
	for _, value := range values {
		_, network, err := net.ParseCIDR(value)
		if err != nil {
			t.Fatalf("invalid test CIDR %q: %v", value, err)
		}
		result = append(result, network)
	}
	return result
}
