package main

import (
	"context"
	"net/http"
	"time"
)

// adminRouterStatus is a read-only, compact snapshot inspired by Pikro's
// monitoring screen. It uses only the existing certificate-verified REST client.
func (a *app) adminRouterStatus(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()

	snapshot, err := a.router.readStatus(ctx)
	if err != nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]any{
			"online": false,
			"error": "não foi possível consultar o estado do MikroTik",
		})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"online": true,
		"identity": snapshot.Identity,
		"version": snapshot.Resource.Version,
		"board": snapshot.Resource.BoardName,
		"uptime": snapshot.Resource.Uptime,
		"cpu_load": snapshot.Resource.CPULoad,
		"free_memory": snapshot.Resource.FreeMemory,
		"total_memory": snapshot.Resource.TotalMemory,
		"free_hdd_space": snapshot.Resource.FreeHDDSpace,
		"clock": snapshot.Clock,
		"interfaces": snapshot.Interfaces,
		"hotspot_hosts": snapshot.HotspotHosts,
		"active_sessions": snapshot.ActiveSessions,
	})
}
