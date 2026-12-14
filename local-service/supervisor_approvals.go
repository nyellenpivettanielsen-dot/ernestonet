package main

import (
	"crypto/rand"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"
)

const supervisorProposalTTL = 5 * time.Minute

type supervisorProposal struct {
	ID          string            `json:"id"`
	Operation   string            `json:"operation"`
	Parameters  map[string]string `json:"parameters"`
	PayloadHash string            `json:"payload_hash"`
	BeforeServers string          `json:"before_servers"`
	ExecutionResult string        `json:"execution_result,omitempty"`
	Status      string            `json:"status"`
	Summary     string            `json:"summary"`
	RequestedBy string            `json:"requested_by"`
	RequestedAt time.Time         `json:"requested_at"`
	ExpiresAt   time.Time         `json:"expires_at"`
	ReviewedBy  string            `json:"reviewed_by,omitempty"`
	ReviewedAt  time.Time         `json:"reviewed_at,omitempty"`
	ExecutedAt  time.Time         `json:"executed_at,omitempty"`
}

type supervisorProposalStore struct {
	mu    sync.Mutex
	path  string
	items map[string]supervisorProposal
}

func newSupervisorProposalStore(path string) (*supervisorProposalStore, error) {
	if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
		return nil, err
	}
	s := &supervisorProposalStore{path: path, items: map[string]supervisorProposal{}}
	raw, err := os.ReadFile(path)
	if err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	if err == nil {
		if err := json.Unmarshal(raw, &s.items); err != nil {
			return nil, fmt.Errorf("decode supervisor proposals: %w", err)
		}
		if s.items == nil {
			s.items = map[string]supervisorProposal{}
		}
	}
	return s, nil
}

func normalizeProposal(operation string, parameters map[string]string) (map[string]string, string, error) {
	if operation != "set_dns_servers" {
		return nil, "", errors.New("operação não permitida")
	}
	if len(parameters) != 1 || strings.TrimSpace(parameters["servers"]) == "" {
		return nil, "", errors.New("parâmetros inválidos para set_dns_servers")
	}
	raw := strings.Split(parameters["servers"], ",")
	if len(raw) < 1 || len(raw) > 3 {
		return nil, "", errors.New("informe de 1 a 3 servidores DNS")
	}
	servers := make([]string, 0, len(raw))
	for _, item := range raw {
		ip := net.ParseIP(strings.TrimSpace(item))
		if ip == nil {
			return nil, "", errors.New("servidor DNS deve ser um endereço IP válido")
		}
		servers = append(servers, ip.String())
	}
	normalized := map[string]string{"servers": strings.Join(servers, ",")}
	return normalized, "Solicitação para alterar os servidores DNS do RouterOS para " + normalized["servers"], nil
}

func proposalPayloadHash(operation string, parameters map[string]string, beforeServers string) string {
	payload, _ := json.Marshal(struct {
		Operation  string            `json:"operation"`
		Parameters map[string]string `json:"parameters"`
		BeforeServers string `json:"before_servers"`
	}{Operation: operation, Parameters: parameters, BeforeServers: beforeServers})
	sum := sha256.Sum256(payload)
	return hex.EncodeToString(sum[:])
}

func (s *supervisorProposalStore) Create(operation string, parameters map[string]string, beforeServers, requester string, now time.Time) (supervisorProposal, error) {
	if s == nil {
		return supervisorProposal{}, errors.New("fila de aprovação indisponível")
	}
	if strings.TrimSpace(requester) == "" {
		return supervisorProposal{}, errors.New("solicitante inválido")
	}
	normalized, summary, err := normalizeProposal(operation, parameters)
	if err != nil {
		return supervisorProposal{}, err
	}
	random := make([]byte, 16)
	if _, err := rand.Read(random); err != nil {
		return supervisorProposal{}, err
	}
	p := supervisorProposal{
		ID:          hex.EncodeToString(random),
		Operation:   operation,
		Parameters:  normalized,
		PayloadHash: proposalPayloadHash(operation, normalized, beforeServers),
		BeforeServers: beforeServers,
		Status:      "pending_approval",
		Summary:     summary,
		RequestedBy: requester,
		RequestedAt: now.UTC(),
		ExpiresAt:   now.UTC().Add(supervisorProposalTTL),
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if len(s.items) >= 1000 {
		return supervisorProposal{}, errors.New("fila de aprovação cheia")
	}
	if _, exists := s.items[p.ID]; exists {
		return supervisorProposal{}, errors.New("colisão de identificador; tente novamente")
	}
	s.items[p.ID] = p
	if err := s.flushLocked(); err != nil {
		delete(s.items, p.ID)
		return supervisorProposal{}, err
	}
	return p, nil
}

func (s *supervisorProposalStore) Review(id, reviewer string, approve bool, now time.Time) (supervisorProposal, error) {
	if s == nil {
		return supervisorProposal{}, errors.New("fila de aprovação indisponível")
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.items[id]
	if !ok {
		return supervisorProposal{}, errNotFound
	}
	if p.Status != "pending_approval" {
		return p, errors.New("proposta não está pendente")
	}
	if !now.Before(p.ExpiresAt) {
		old := p
		p.Status = "expired"
		s.items[id] = p
		if err := s.flushLocked(); err != nil {
			s.items[id] = old
			return supervisorProposal{}, err
		}
		return p, errors.New("proposta expirada")
	}
	if p.PayloadHash != proposalPayloadHash(p.Operation, p.Parameters, p.BeforeServers) {
		old := p
		p.Status = "invalidated"
		s.items[id] = p
		if err := s.flushLocked(); err != nil {
			s.items[id] = old
			return supervisorProposal{}, err
		}
		return p, errors.New("conteúdo da proposta foi alterado; autorização cancelada")
	}
	if strings.TrimSpace(reviewer) == "" {
		return supervisorProposal{}, errors.New("revisor inválido")
	}
	if approve {
		p.Status = "approved_pending_execution"
	} else {
		p.Status = "rejected"
	}
	p.ReviewedBy = reviewer
	p.ReviewedAt = now.UTC()
	old := s.items[id]
	s.items[id] = p
	if err := s.flushLocked(); err != nil {
		s.items[id] = old
		return supervisorProposal{}, err
	}
	return p, nil
}


func (s *supervisorProposalStore) ClaimExecution(id string, now time.Time) (supervisorProposal, error) {
	if s == nil { return supervisorProposal{}, errors.New("fila de aprovação indisponível") }
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.items[id]
	if !ok { return supervisorProposal{}, errNotFound }
	if p.Status != "approved_pending_execution" { return p, errors.New("proposta não está autorizada para execução") }
	if !now.Before(p.ExpiresAt) {
		old := p
		p.Status = "expired"
		s.items[id] = p
		if err := s.flushLocked(); err != nil { s.items[id] = old; return supervisorProposal{}, err }
		return p, errors.New("autorização expirada")
	}
	if p.PayloadHash != proposalPayloadHash(p.Operation, p.Parameters, p.BeforeServers) {
		old := p
		p.Status = "invalidated"
		s.items[id] = p
		if err := s.flushLocked(); err != nil { s.items[id] = old; return supervisorProposal{}, err }
		return p, errors.New("conteúdo da proposta foi alterado; execução cancelada")
	}
	old := p
	p.Status = "executing"
	s.items[id] = p
	if err := s.flushLocked(); err != nil { s.items[id] = old; return supervisorProposal{}, err }
	return p, nil
}

func (s *supervisorProposalStore) FinishExecution(id, status, result string, now time.Time) (supervisorProposal, error) {
	if s == nil { return supervisorProposal{}, errors.New("fila de aprovação indisponível") }
	if status != "executed" && status != "execution_failed" { return supervisorProposal{}, errors.New("estado final inválido") }
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.items[id]
	if !ok { return supervisorProposal{}, errNotFound }
	if p.Status != "executing" { return p, errors.New("proposta não está em execução") }
	old := p
	p.Status = status
	p.ExecutionResult = result
	p.ExecutedAt = now.UTC()
	s.items[id] = p
	if err := s.flushLocked(); err != nil { s.items[id] = old; return supervisorProposal{}, err }
	return p, nil
}

func (s *supervisorProposalStore) List() []supervisorProposal {
	if s == nil {
		return []supervisorProposal{}
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	out := make([]supervisorProposal, 0, len(s.items))
	for _, p := range s.items {
		out = append(out, p)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].RequestedAt.After(out[j].RequestedAt) })
	return out
}

func (s *supervisorProposalStore) flushLocked() error {
	raw, err := json.Marshal(s.items)
	if err != nil {
		return err
	}
	tmp := s.path + ".tmp"
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0600)
	if err != nil {
		return err
	}
	if err := f.Chmod(0600); err != nil {
		_ = f.Close()
		return err
	}
	if _, err := f.Write(raw); err != nil {
		_ = f.Close()
		return err
	}
	if err := f.Sync(); err != nil {
		_ = f.Close()
		return err
	}
	if err := f.Close(); err != nil {
		return err
	}
	if err := os.Rename(tmp, s.path); err != nil {
		return err
	}
	if dir, err := os.Open(filepath.Dir(s.path)); err == nil {
		_ = dir.Sync()
		_ = dir.Close()
	}
	return nil
}

func (a *app) supervisorProposalCreate(w http.ResponseWriter, r *http.Request) {
	identity, _ := r.Context().Value(adminIdentityKey{}).(adminIdentity)
	var req struct {
		Operation  string            `json:"operation"`
		Parameters map[string]string `json:"parameters"`
	}
	if err := decodeJSONBody(w, r, 4096, &req); err != nil {
		writeJSON(w, 400, map[string]string{"error": "requisição inválida"})
		return
	}
	if _, _, err := normalizeProposal(req.Operation, req.Parameters); err != nil {
		writeJSON(w, 400, map[string]string{"error": err.Error()})
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
	defer cancel()
	beforeServers, err := readRouterDNSServers(ctx, a.router)
	if err != nil {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "não foi possível capturar o estado DNS atual"})
		return
	}
	desired, _ := canonicalDNSServers(req.Parameters["servers"], false)
	if desired == beforeServers {
		writeJSON(w, 400, map[string]string{"error": "os servidores DNS solicitados já estão configurados"})
		return
	}
	proposal, err := a.proposals.Create(req.Operation, req.Parameters, beforeServers, identity.Phone, time.Now().UTC())
	if err != nil {
		writeJSON(w, 400, map[string]string{"error": err.Error()})
		return
	}
	writeJSON(w, 201, map[string]any{"proposal": proposal, "note": "A proposta registra o DNS anterior e o solicitado. Somente o owner pode aprovar; execução permanece desativada até homologação."})
}

func (a *app) supervisorProposalList(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, 200, map[string]any{"proposals": a.proposals.List()})
}

func (a *app) supervisorProposalReview(approve bool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		identity, _ := r.Context().Value(adminIdentityKey{}).(adminIdentity)
		proposal, err := a.proposals.Review(r.PathValue("id"), identity.Phone, approve, time.Now().UTC())
		if err != nil {
			writeJSON(w, 409, map[string]any{"error": err.Error(), "proposal": proposal})
			return
		}
		writeJSON(w, 200, map[string]any{
			"proposal": proposal,
			"note": "A autorização foi registrada. A execução exige a rota separada do owner e SUPERVISOR_WRITE_ENABLED=true.",
		})
	}
}
