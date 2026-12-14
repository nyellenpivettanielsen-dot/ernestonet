package main

import (
	"context"
	"fmt"
	"net/http"
	"time"
)

// supervisorPaths is deliberately closed: callers cannot supply RouterOS paths
// or commands. Every operation in this first release is an HTTP GET.
var supervisorPaths = []string{
	"/system/resource",
	"/interface",
	"/ip/address",
	"/ip/route",
	"/ip/dhcp-server",
	"/ip/hotspot",
	"/ip/hotspot/active",
	"/ip/firewall/filter",
	"/ip/firewall/nat",
	"/ip/service",
	"/certificate",
	"/container",
	"/interface/veth",
	"/disk",
}

type supervisorSnapshot struct {
	CheckedAt        string              `json:"checked_at"`
	Router           map[string]string   `json:"router"`
	Interfaces       []map[string]string `json:"interfaces"`
	Addresses        []map[string]string `json:"addresses"`
	Routes           []map[string]string `json:"routes"`
	DHCPServers      []map[string]string `json:"dhcp_servers"`
	Hotspots         []map[string]string `json:"hotspots"`
	ActiveSessions   int                 `json:"active_sessions"`
	FirewallFilters  []map[string]string `json:"firewall_filters"`
	NATRules         []map[string]string `json:"nat_rules"`
	Services         []map[string]string `json:"services"`
	Certificates     []map[string]string `json:"certificates"`
	Containers       []map[string]string `json:"containers"`
	VETH             []map[string]string `json:"veth"`
	Disks            []map[string]string `json:"disks"`
}

func (c *routerOSClient) supervisorRead(ctx context.Context, path string) ([]map[string]any, error) {
	allowed := false
	for _, candidate := range supervisorPaths {
		if path == candidate {
			allowed = true
			break
		}
	}
	if !allowed {
		return nil, fmt.Errorf("supervisor path is not allowlisted")
	}
	var rows []map[string]any
	if err := c.request(ctx, http.MethodGet, path, nil, &rows); err != nil {
		return nil, err
	}
	return rows, nil
}

func supervisorFields(rows []map[string]any, fields ...string) []map[string]string {
	out := make([]map[string]string, 0, len(rows))
	for _, row := range rows {
		item := make(map[string]string, len(fields))
		for _, field := range fields {
			if value, ok := row[field]; ok && value != nil {
				item[field] = fmt.Sprint(value)
			}
		}
		out = append(out, item)
	}
	return out
}

func supervisorFirst(rows []map[string]any, fields ...string) map[string]string {
	out := map[string]string{}
	if len(rows) == 0 {
		return out
	}
	for _, field := range fields {
		if value, ok := rows[0][field]; ok && value != nil {
			out[field] = fmt.Sprint(value)
		}
	}
	return out
}

// supervisorDiagnostics returns a deliberately redacted operational snapshot.
// It never returns active usernames/MACs, disk serials, certificate private-key
// material, secrets, arbitrary file contents, or RouterOS command output.
func (a *app) supervisorDiagnostics(w http.ResponseWriter, r *http.Request) {
	if a.router == nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "conexão RouterOS indisponível"})
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
	defer cancel()

	read := func(path string) ([]map[string]any, bool) {
		rows, err := a.router.supervisorRead(ctx, path)
		return rows, err == nil
	}
	resource, ok := read("/system/resource")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "não foi possível consultar o estado do RouterOS"})
		return
	}
	interfaces, ok := read("/interface")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar interfaces"})
		return
	}
	addresses, ok := read("/ip/address")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar endereços"})
		return
	}
	routes, ok := read("/ip/route")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar rotas"})
		return
	}
	dhcp, ok := read("/ip/dhcp-server")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar DHCP"})
		return
	}
	hotspots, ok := read("/ip/hotspot")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar Hotspot"})
		return
	}
	active, ok := read("/ip/hotspot/active")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar sessões Hotspot"})
		return
	}
	filters, ok := read("/ip/firewall/filter")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar firewall filter"})
		return
	}
	nat, ok := read("/ip/firewall/nat")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar NAT"})
		return
	}
	services, ok := read("/ip/service")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar serviços"})
		return
	}
	certificates, ok := read("/certificate")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar certificados"})
		return
	}
	containers, ok := read("/container")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar Containers"})
		return
	}
	veth, ok := read("/interface/veth")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar interfaces VETH"})
		return
	}
	disks, ok := read("/disk")
	if !ok {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "falha ao consultar armazenamento"})
		return
	}

	snapshot := supervisorSnapshot{
		CheckedAt:       time.Now().UTC().Format(time.RFC3339),
		Router:          supervisorFirst(resource, "version", "board-name", "architecture-name", "cpu-load", "free-memory", "total-memory", "free-hdd-space", "total-hdd-space", "uptime"),
		Interfaces:      supervisorFields(interfaces, "name", "type", "running", "disabled"),
		Addresses:       supervisorFields(addresses, "address", "interface", "disabled"),
		Routes:          supervisorFields(routes, "dst-address", "gateway", "active", "disabled"),
		DHCPServers:     supervisorFields(dhcp, "name", "interface", "disabled"),
		Hotspots:        supervisorFields(hotspots, "name", "interface", "profile", "disabled"),
		ActiveSessions:  len(active),
		FirewallFilters: supervisorFields(filters, "chain", "action", "protocol", "dst-port", "in-interface", "in-interface-list", "out-interface-list", "disabled"),
		NATRules:        supervisorFields(nat, "chain", "action", "protocol", "dst-port", "in-interface-list", "out-interface-list", "to-addresses", "to-ports", "disabled"),
		Services:        supervisorFields(services, "name", "port", "disabled", "address"),
		Certificates:    supervisorFields(certificates, "name", "common-name", "trusted", "invalid", "revoked", "expires-after", "not-before-valid", "not-after-valid"),
		Containers:      supervisorFields(containers, "name", "status", "interface", "disabled"),
		VETH:            supervisorFields(veth, "name", "address", "gateway", "disabled"),
		Disks:           supervisorFields(disks, "slot", "fs", "mount-point", "free", "size", "mount-read-only"),
	}
	writeJSON(w, http.StatusOK, snapshot)
}
