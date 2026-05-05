# ============================================================
#  Media Server Makefile
#  Jellyfin + Caddy (reverse proxy) via Docker Compose
# ============================================================

COMPOSE_FILE := docker-compose.yml
SERVICE      := jellyfin

.DEFAULT_GOAL := help

# ── Help ─────────────────────────────────────────────────────
.PHONY: help
help:
	@echo ""
	@echo "  Media Server — Makefile Commands"
	@echo "  ================================="
	@echo ""
	@echo "  Lifecycle:"
	@echo "    make up          Start Jellyfin + Caddy (detached)"
	@echo "    make down        Stop and remove containers"
	@echo "    make restart     Restart all compose services"
	@echo "    make stop        Stop without removing"
	@echo "    make start       Start existing stopped containers"
	@echo ""
	@echo "  Build / Update:"
	@echo "    make pull        Pull latest images"
	@echo "    make update      Pull + recreate containers"
	@echo "    make rebuild     Force rebuild without cache"
	@echo ""
	@echo "  Monitoring:"
	@echo "    make logs          Tail Jellyfin logs"
	@echo "    make logs-caddy    Tail Caddy logs"
	@echo "    make logs-all      Tail all services"
	@echo "    make logs-n        Last 100 lines (Jellyfin)"
	@echo "    make status        Running containers"
	@echo "    make stats         Live resource usage"
	@echo "    make ps            Docker Compose process list"
	@echo ""
	@echo "  Maintenance:"
	@echo "    make shell       Shell inside Jellyfin container"
	@echo "    make prune       Remove unused images/volumes"
	@echo "    make backup      Backup Jellyfin config"
	@echo "    make restore     Restore Jellyfin config"
	@echo ""
	@echo "  Jellyfin / proxy:"
	@echo "    UI via Caddy → http://movie.kyawphyothu.com (Tailscale DNS / MagicDNS)"
	@echo "    Point that name at this machine; Jellyfin → Networking:"
	@echo "    Published server URL + Known Proxies (Docker subnet) if needed."
	@echo ""

# ── Lifecycle ────────────────────────────────────────────────
.PHONY: up
up:
	docker compose -f $(COMPOSE_FILE) up -d
	@echo "✅  Stack started → http://movie.kyawphyothu.com (via Tailscale DNS)"

.PHONY: down
down:
	docker compose -f $(COMPOSE_FILE) down
	@echo "🛑  Stack stopped and removed"

.PHONY: restart
restart:
	docker compose -f $(COMPOSE_FILE) restart
	@echo "🔄  Services restarted"

.PHONY: stop
stop:
	docker compose -f $(COMPOSE_FILE) stop
	@echo "⏸️   Stack stopped (containers preserved)"

.PHONY: start
start:
	docker compose -f $(COMPOSE_FILE) start
	@echo "▶️   Stack started → http://movie.kyawphyothu.com"

# ── Build / Update ───────────────────────────────────────────
.PHONY: pull
pull:
	docker compose -f $(COMPOSE_FILE) pull

.PHONY: update
update: pull
	docker compose -f $(COMPOSE_FILE) up -d --force-recreate
	@echo "⬆️   Images updated and stack recreated"

.PHONY: rebuild
rebuild:
	docker compose -f $(COMPOSE_FILE) up -d --build --no-cache
	@echo "🔨  Stack rebuilt from scratch"

# ── Monitoring ───────────────────────────────────────────────
.PHONY: logs
logs:
	docker compose -f $(COMPOSE_FILE) logs -f $(SERVICE)

.PHONY: logs-caddy
logs-caddy:
	docker compose -f $(COMPOSE_FILE) logs -f caddy

.PHONY: logs-all
logs-all:
	docker compose -f $(COMPOSE_FILE) logs -f

.PHONY: logs-n
logs-n:
	docker compose -f $(COMPOSE_FILE) logs --tail=100 $(SERVICE)

.PHONY: status
status:
	docker compose -f $(COMPOSE_FILE) ps

.PHONY: stats
stats:
	docker stats jellyfin caddy

.PHONY: ps
ps:
	docker compose -f $(COMPOSE_FILE) ps

# ── Maintenance ──────────────────────────────────────────────
.PHONY: shell
shell:
	docker exec -it $(SERVICE) /bin/bash

.PHONY: prune
prune:
	docker image prune -f
	docker volume prune -f
	@echo "🧹  Unused images and volumes removed"

BACKUP_DIR  := ./backups
BACKUP_FILE := $(BACKUP_DIR)/jellyfin-config-$(shell date +%Y%m%d-%H%M%S).tar.gz

.PHONY: backup
backup:
	@mkdir -p $(BACKUP_DIR)
	tar -czf $(BACKUP_FILE) -C /mnt/data/config jellyfin
	@echo "💾  Config backed up → $(BACKUP_FILE)"

.PHONY: restore
restore:
	@if [ -z "$(FILE)" ]; then \
		echo "❌  Usage: make restore FILE=./backups/<filename>.tar.gz"; \
		exit 1; \
	fi
	docker compose -f $(COMPOSE_FILE) stop $(SERVICE)
	tar -xzf $(FILE) -C /mnt/data/config
	docker compose -f $(COMPOSE_FILE) start $(SERVICE)
	@echo "✅  Config restored from $(FILE)"
