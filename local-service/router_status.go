package main

import (
	"context"
	"net/http"
	"strings"
	"time"
)

// adminRouterStatus is a read-only, compact snapshot inspired by Pikro's
// monitoring screen. It deliberately exposes no router secrets or config
// mutation actions and uses the existing verified HTTPS REST transport.
func (a *app) adminRouterStatus(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()

	var resource map[string]string
	if err := a.router.request(ctx, http.MethodGet, "/system/resource", nil, &resource); err != nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]any{
			"online": false,
			"error": "não foi possível consultar o estado do MikroTik",
		})
		return
	}

	var identity map[string]string
	if err := a.router.request(ctx, http.MethodGet, "/system/identity", nil, &identity); err != nil {
		identity = map[string]string{}
	}
	var clock map[string]string
	if err := a.router.request(ctx, http.MethodGet, "/system/clock", nil, &clock); err != nil {
		clock = map[string]string{}
	}
	var interfaces []map[string]string
	if err := a.router.request(ctx, http.MethodGet, "/interface", nil, &interfaces); err != nil {
		interfaces = []map[string]string{}
	}
	var hosts []map[string]string
	if err := a.router.request(ctx, http.MethodGet, "/ip/hotspot/host", nil, &hosts); err != nil {
		// Host table is optional on routers where the API user cannot read it.
		hosts = []map[string]string{}
	}

	var sessions []hotspotActiveSession
	if err := a.router.request(ctx, http.MethodGet, "/ip/hotspot/active", nil, &sessions); err != nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]any{
			"online": false,
			"error": "roteador respondeu parcialmente; sessões indisponíveis",
		})
		return
	}

	activeInterfaces := make([]map[string]any, 0, len(interfaces))
	for _, iface := range interfaces {
		name := strings.TrimSpace(iface["name"])
		if name == "" {
			continue
		}
		activeInterfaces = append(activeInterfaces, map[string]any{
			"name": name,
			"type": iface["type"],
			"running": iface["running"] == "true",
			"disabled": iface["disabled"] == "true",
			"mac": iface["mac-address"],
		})
	}

	writeJSON(w, http.StatusOK, map[string]any{
		"online": true,
		"identity": identity["name"],
		"version": resource["version"],
		"board": resource["board-name"],
		"uptime": resource["uptime"],
		"cpu_load": resource["cpu-load"],
		"free_memory": resource["free-memory"],
		"total_memory": resource["total-memory"],
		"free_hdd_space": resource["free-hdd-space"],
		"clock": clock,
		"interfaces": activeInterfaces,
		"hotspot_hosts": len(hosts),
		"active_sessions": len(sessions),
	})
}
