package main

import (
	"context"
	"errors"
	"fmt"
	"net/http"\n\t"net"\n\t"time"
	"strings"
)

func canonicalDNSServers(value string, allowEmpty bool) (string, error) {
	value = strings.TrimSpace(value)
	if value == "" {
		if allowEmpty { return "", nil }
		return "", errors.New("servidores DNS não podem ficar vazios")
	}
	parts := strings.Split(value, ",")
	if len(parts) > 3 { return "", errors.New("máximo de três servidores DNS") }
	normalized := make([]string, 0, len(parts))
	for _, part := range parts {
		ip := netParseIP(strings.TrimSpace(part))
		if ip == "" { return "", errors.New("endereço DNS inválido") }
		normalized = append(normalized, ip)
	}
	return strings.Join(normalized, ","), nil
}

// netParseIP returns the canonical textual form of an IP address.
func netParseIP(value string) string {
	ip := net.ParseIP(value)
	if ip == nil { return "" }
	return ip.String()
}

func readRouterDNSServers(ctx context.Context, router *routerOSClient) (string, error) {
	if router == nil { return "", errors.New("conexão RouterOS indisponível") }
	var settings map[string]any
	if err := router.request(ctx, http.MethodGet, "/ip/dns", nil, &settings); err != nil {
		return "", fmt.Errorf("não foi possível ler DNS atual")
	}
	raw, _ := settings["servers"].(string)
	return canonicalDNSServers(raw, true)
}

// applySupervisorDNS is the only write operation in this first executor.
// It uses a fixed RouterOS endpoint and refuses to overwrite a state that
// differs from the snapshot shown to and approved by the owner.
func applySupervisorDNS(ctx context.Context, router *routerOSClient, before, desired string) error {
	before, err := canonicalDNSServers(before, true)
	if err != nil { return errors.New("estado DNS anterior inválido; execução bloqueada") }
	desired, err = canonicalDNSServers(desired, false)
	if err != nil { return errors.New("novo estado DNS inválido; execução bloqueada") }

	current, err := readRouterDNSServers(ctx, router)
	if err != nil { return err }
	if current != before {
		return errors.New("DNS do roteador mudou desde a aprovação; nenhuma alteração foi aplicada")
	}
	if current == desired { return nil }

	writeErr := router.request(ctx, http.MethodPost, "/ip/dns/set", map[string]string{"servers": desired}, nil)
	verified, verifyErr := readRouterDNSServers(ctx, router)
	if verifyErr != nil {
		return errors.New("não foi possível confirmar o resultado; estado exige inspeção manual")
	}
	if verified == desired { return nil }
	if writeErr != nil && verified == before {
		return errors.New("RouterOS recusou a alteração; configuração anterior permaneceu intacta")
	}
	return errors.New("resultado DNS divergente; execução interrompida para inspeção manual")
}

func (a *app) supervisorProposalExecute(w http.ResponseWriter, r *http.Request) {
	if !a.supervisorWriteEnabled {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "executor supervisionado desativado até homologação física"})
		return
	}
	if a.router == nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "conexão RouterOS indisponível"})
		return
	}
	id := r.PathValue("id")
	proposal, err := a.proposals.ClaimExecution(id, time.Now().UTC())
	if err != nil {
		writeJSON(w, http.StatusConflict, map[string]any{"error": err.Error(), "proposal": proposal})
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()

	var executionErr error
	switch proposal.Operation {
	case "set_dns_servers":
		executionErr = applySupervisorDNS(ctx, a.router, proposal.BeforeServers, proposal.Parameters["servers"])
	default:
		executionErr = errors.New("operação sem executor")
	}
	if executionErr != nil {
		finished, finishErr := a.proposals.FinishExecution(id, "execution_failed", "não aplicado ou requer inspeção manual", time.Now().UTC())
		if finishErr != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "falha ao registrar resultado; proposta bloqueada em estado executing"})
			return
		}
		writeJSON(w, http.StatusConflict, map[string]any{"error": executionErr.Error(), "proposal": finished})
		return
	}
	finished, err := a.proposals.FinishExecution(id, "executed", "servidores DNS verificados após alteração", time.Now().UTC())
	if err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "alteração verificada, mas não foi possível registrar o resultado; confira o roteador"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"proposal": finished, "note": "alteração aplicada e conferida no RouterOS"})
}
