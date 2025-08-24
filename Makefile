# PostgreSQL CI Makefile
# Simple commands for testing PostgreSQL with pgTAP

# Variables
PG_VERSION ?= 16
SCHEMA_NAME ?= public
POSTGRES_DB ?= testdb
POSTGRES_USER ?= postgres
POSTGRES_PASSWORD ?= postgres
DOCKER_DIR ?= docker

# Colors
BLUE := \033[34m
GREEN := \033[32m
YELLOW := \033[33m
RED := \033[31m
NC := \033[0m

.PHONY: help build up down clean test logs connect
.DEFAULT_GOAL := help

## Core commands
help: ## Show this help message
	@echo "$(BLUE)PostgreSQL CI Testing Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(YELLOW)Usage:$(NC)"
	@echo "  make test                    # Run full test suite"
	@echo "  make test PG_VERSION=17      # Test with PostgreSQL 17"
	@echo "  make clean                   # Clean up containers"

build: ## Build containers
	@echo "$(BLUE)🔨 Building PostgreSQL $(PG_VERSION) container...$(NC)"
	@cd $(DOCKER_DIR) && \
	PG_VERSION=$(PG_VERSION) \
	docker-compose build

up: build ## Start database
	@echo "$(BLUE)🚀 Starting PostgreSQL $(PG_VERSION) container...$(NC)"
	@cd $(DOCKER_DIR) && \
	PG_VERSION=$(PG_VERSION) \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose up -d postgres
	@$(MAKE) wait-ready

wait-ready: ## Wait for PostgreSQL to be ready
	@echo "$(YELLOW)⏳ Waiting for PostgreSQL to be ready...$(NC)"
	@for i in $$(seq 1 30); do \
		if (cd $(DOCKER_DIR) && docker-compose exec -T postgres pg_isready -U $(POSTGRES_USER) -d $(POSTGRES_DB)) >/dev/null 2>&1; then \
			echo "$(GREEN)✅ PostgreSQL is ready!$(NC)"; \
			break; \
		fi; \
		echo "Waiting... ($$i/30)"; \
		sleep 2; \
		if [ $$i -eq 30 ]; then \
			echo "$(RED)❌ Timeout waiting for PostgreSQL$(NC)"; \
			$(MAKE) logs; \
			exit 1; \
		fi; \
	done

down: ## Stop containers
	@echo "$(YELLOW)⏹️ Stopping containers...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose down

clean: ## Clean up everything
	@echo "$(YELLOW)🧹 Cleaning up containers and volumes...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose down -v
	@docker system prune -f >/dev/null 2>&1 || true

test: up ## Run full test suite
	@echo "$(BLUE)🧪 Running pgTAP tests with pg_prove...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose up --exit-code-from test-runner test-runner
	@if [ $$? -eq 0 ]; then \
		echo "$(GREEN)🎉 All tests passed!$(NC)"; \
	else \
		echo "$(RED)❌ Some tests failed$(NC)"; \
		$(MAKE) logs; \
		exit 1; \
	fi

logs: ## Show container logs
	@echo "$(BLUE)📋 Container logs:$(NC)"
	@cd $(DOCKER_DIR) && docker-compose logs

connect: ## Connect to database
	@echo "$(BLUE)🔌 Connecting to PostgreSQL...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose exec postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB)

## CI commands
ci-test: ## Run tests for CI (same as test)
	@$(MAKE) test PG_VERSION=$(PG_VERSION)

test-all: ## Test all PostgreSQL versions
	@echo "$(BLUE)🔄 Testing all PostgreSQL versions...$(NC)"
	@for version in 15 16 17 18; do \
		echo "$(YELLOW)Testing PostgreSQL $$version...$(NC)"; \
		$(MAKE) test PG_VERSION=$$version || exit 1; \
		$(MAKE) clean; \
	done
	@echo "$(GREEN)✅ All versions tested successfully!$(NC)"

## Development helpers  
dev: up ## Start development environment
	@echo "$(GREEN)💻 Development environment ready!$(NC)"
	@echo "$(YELLOW)Commands:$(NC)"
	@echo "  make connect    - Connect to database"
	@echo "  make logs       - View logs"
	@echo "  make down       - Stop when done"

shell: ## Get shell access to container
	@cd $(DOCKER_DIR) && docker-compose exec postgres sh

## Validation
check: ## Quick validation of files
	@echo "$(BLUE)🔍 Checking files...$(NC)"
	@find sql -name "*.sql" -type f | wc -l | xargs echo "SQL files:"
	@find tests -name "*.sql" -type f | wc -l | xargs echo "Test files:"
	@echo "$(GREEN)✅ File check complete$(NC)"