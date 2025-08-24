# PostgreSQL CI with pgTAP and PostGIS
# Makefile for easy development and CI/CD management

# Default configuration
PG_VERSION ?= 16
SCHEMA_NAME ?= public
POSTGRES_DB ?= testdb
POSTGRES_USER ?= postgres
POSTGRES_PASSWORD ?= postgres

# Docker compose file location
COMPOSE_FILE = docker/docker-compose.yml
DOCKER_DIR = docker

# Colors for output
RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[1;33m
BLUE = \033[0;34m
NC = \033[0m # No Color

.PHONY: help build up down clean test test-only logs connect status restart
.PHONY: build-16 build-17 build-18 test-all-versions lint format check
.PHONY: init-db reset-db backup-db restore-db
.DEFAULT_GOAL := help

## Help command
help: ## Show this help message
	@echo "$(BLUE)PostgreSQL CI with pgTAP and PostGIS$(NC)"
	@echo "======================================"
	@echo ""
	@echo "$(YELLOW)Available commands:$(NC)"
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z_-]+:.*##/ { \
		printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2 \
	}' $(MAKEFILE_LIST)
	@echo ""
	@echo "$(YELLOW)Configuration (override with env vars):$(NC)"
	@echo "  PG_VERSION=$(PG_VERSION)"
	@echo "  SCHEMA_NAME=$(SCHEMA_NAME)"
	@echo "  POSTGRES_DB=$(POSTGRES_DB)"
	@echo "  POSTGRES_USER=$(POSTGRES_USER)"
	@echo ""
	@echo "$(YELLOW)Examples:$(NC)"
	@echo "  make build PG_VERSION=17 SCHEMA_NAME=myschema"
	@echo "  make test SCHEMA_NAME=production"
	@echo "  make test-all-versions"

## Core commands
build: ## Build PostgreSQL container with specified version
	@echo "$(BLUE)🔨 Building PostgreSQL $(PG_VERSION) container...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose build \
		--build-arg PG_VERSION=$(PG_VERSION)

up: build ## Build and start PostgreSQL container
	@echo "$(BLUE)🚀 Starting PostgreSQL $(PG_VERSION) container...$(NC)"
	@cd $(DOCKER_DIR) && \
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

down: ## Stop and remove containers
	@echo "$(YELLOW)🛑 Stopping containers...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose down

clean: ## Stop containers and remove volumes
	@echo "$(YELLOW)🧹 Cleaning up containers and volumes...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose down -v
	@docker system prune -f >/dev/null 2>&1 || true

test: up ## Run full test suite (build + database setup + tests)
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

test-psql: up ## Run tests with psql (legacy method)
	@echo "$(BLUE)🧪 Running pgTAP tests with psql...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres sh -c "cd /tests && for test in *.sql; do if [ -f \"$$test\" ]; then echo 'Running test: $$test'; PGPASSWORD=$$POSTGRES_PASSWORD psql -h postgres -U $$POSTGRES_USER -d $$POSTGRES_DB -f $$test; fi; done"

test-only: ## Run tests without rebuilding (assumes containers are running)
	@echo "$(BLUE)🧪 Running pgTAP tests (test-only mode)...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose up --exit-code-from test-runner test-runner

## Version-specific builds
build-15: ## Build with PostgreSQL 15
	@$(MAKE) build PG_VERSION=15

build-16: ## Build with PostgreSQL 16
	@$(MAKE) build PG_VERSION=16

build-17: ## Build with PostgreSQL 17
	@$(MAKE) build PG_VERSION=17

build-18: ## Build with PostgreSQL 18
	@$(MAKE) build PG_VERSION=18

## Multi-version testing
test-all-versions: clean ## Test against all PostgreSQL versions (15, 16, 17, 18)
	@echo "$(BLUE)🔄 Testing against all PostgreSQL versions...$(NC)"
	@for version in 15 16 17 18; do \
		echo "$(YELLOW)Testing PostgreSQL $$version...$(NC)"; \
		$(MAKE) test PG_VERSION=$$version || exit 1; \
		$(MAKE) clean; \
		sleep 2; \
	done
	@echo "$(GREEN)🎉 All versions tested successfully!$(NC)"

## Database management
init-db: up ## Initialize database with fresh data
	@echo "$(BLUE)🗄️ Database already initialized during startup$(NC)"
	@$(MAKE) verify

reset-db: ## Reset database (clean + rebuild)
	@echo "$(YELLOW)🔄 Resetting database...$(NC)"
	@$(MAKE) clean
	@$(MAKE) up
	@$(MAKE) verify

verify: ## Verify database setup and extensions
	@echo "$(BLUE)🔍 Verifying database setup...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "SELECT version();"
	@echo ""
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "SELECT PostGIS_Version();"
	@echo ""
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "SELECT extname, extversion FROM pg_extension WHERE extname IN ('postgis', 'pgtap') ORDER BY extname;"

## Debugging and utilities
logs: ## Show container logs
	@echo "$(BLUE)📋 Container logs:$(NC)"
	@cd $(DOCKER_DIR) && docker-compose logs

logs-postgres: ## Show PostgreSQL logs only
	@cd $(DOCKER_DIR) && docker-compose logs postgres

logs-follow: ## Follow container logs in real-time
	@cd $(DOCKER_DIR) && docker-compose logs -f

connect: ## Connect to PostgreSQL database
	@echo "$(BLUE)🔌 Connecting to PostgreSQL database...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose exec postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB)

status: ## Show container status
	@cd $(DOCKER_DIR) && docker-compose ps

restart: ## Restart containers
	@$(MAKE) down
	@$(MAKE) up

## CI/CD helpers
ci-test: ## Run tests suitable for CI environment
	@echo "$(BLUE)🤖 Running CI tests for PostgreSQL $(PG_VERSION)...$(NC)"
	@$(MAKE) build
	@$(MAKE) test
	@echo "$(GREEN)✅ CI tests completed for PostgreSQL $(PG_VERSION)$(NC)"

ci-test-all: ## Run CI tests for all PostgreSQL versions
	@echo "$(BLUE)🤖 Running CI tests for all PostgreSQL versions...$(NC)"
	@$(MAKE) test-all-versions
	@echo "$(GREEN)✅ All CI tests completed$(NC)"

## Development helpers
dev-up: ## Start development environment (keeps containers running)
	@$(MAKE) up
	@echo "$(GREEN)💻 Development environment ready!$(NC)"
	@echo "$(YELLOW)Useful commands:$(NC)"
	@echo "  make connect    - Connect to database"
	@echo "  make test-only  - Run tests"
	@echo "  make logs       - View logs"
	@echo "  make down       - Stop when done"

shell: ## Get shell access to PostgreSQL container
	@cd $(DOCKER_DIR) && docker-compose exec postgres sh

## File validation
check-sql: ## Check SQL files for basic syntax
	@echo "$(BLUE)🔍 Checking SQL files...$(NC)"
	@find sql -name "*.sql" -type f | while read file; do \
		echo "Checking $$file..."; \
		if ! grep -q "SCHEMA_NAME" "$$file"; then \
			echo "$(YELLOW)Warning: $$file doesn't use SCHEMA_NAME placeholder$(NC)"; \
		fi; \
	done

check-tests: ## Check pgTAP test files
	@echo "$(BLUE)🔍 Checking pgTAP test files...$(NC)"
	@find tests -name "*.sql" -type f | while read file; do \
		echo "Checking $$file..."; \
		if ! grep -q "plan\|finish" "$$file"; then \
			echo "$(YELLOW)Warning: $$file might not be a valid pgTAP test$(NC)"; \
		fi; \
	done

list-tests: ## List all available test files
	@echo "$(BLUE)📋 Available test files:$(NC)"
	@find tests -name "*.sql" -type f | sort | while read file; do \
		description=$$(head -3 "$$file" | grep -E "^--" | tail -1 | sed 's/^-- *//'); \
		echo "  $(GREEN)$$file$(NC) - $$description"; \
	done

test-single: ## Run a single test file (usage: make test-single TEST=01-basic-tests.sql)
ifndef TEST
	@echo "$(RED)Error: Please specify TEST parameter$(NC)"
	@echo "Example: make test-single TEST=01-basic-tests.sql"
	@echo "Use 'make list-tests' to see available tests"
	@exit 1
endif
	@echo "$(BLUE)🧪 Running single test: $(TEST)$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -f /tests/$(TEST)

test-verbose: up ## Run tests with verbose output
	@echo "$(BLUE)🧪 Running pgTAP tests (verbose)...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres sh -c "cd /tests && for test in *.sql; do echo '=== Running $$test ==='; PGPASSWORD=$$POSTGRES_PASSWORD psql -h postgres -U $$POSTGRES_USER -d $$POSTGRES_DB -f $$test; echo ''; done"

test-prove: up ## Run tests with pg_prove (TAP format)
	@echo "$(BLUE)🧪 Running pgTAP tests with pg_prove...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres sh -c "cd /tests && PGHOST=postgres PGPORT=5432 PGUSER=$$POSTGRES_USER PGDATABASE=$$POSTGRES_DB PGPASSWORD=$$POSTGRES_PASSWORD pg_prove --verbose *.sql"

test-prove-pretty: up ## Run tests with pg_prove in pretty format
	@echo "$(BLUE)🧪 Running pgTAP tests with pg_prove (pretty format)...$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres sh -c "cd /tests && PGHOST=postgres PGPORT=5432 PGUSER=$$POSTGRES_USER PGDATABASE=$$POSTGRES_DB PGPASSWORD=$$POSTGRES_PASSWORD pg_prove --pretty *.sql"

test-prove-single: ## Run single test with pg_prove (usage: make test-prove-single TEST=01-basic-tests.sql)
ifndef TEST
	@echo "$(RED)Error: Please specify TEST parameter$(NC)"
	@echo "Example: make test-prove-single TEST=01-basic-tests.sql"
	@echo "Use 'make list-tests' to see available tests"
	@exit 1
endif
	@echo "$(BLUE)🧪 Running single test with pg_prove: $(TEST)$(NC)"
	@cd $(DOCKER_DIR) && \
	SCHEMA_NAME=$(SCHEMA_NAME) \
	POSTGRES_DB=$(POSTGRES_DB) \
	POSTGRES_USER=$(POSTGRES_USER) \
	POSTGRES_PASSWORD=$(POSTGRES_PASSWORD) \
	docker-compose exec -T postgres sh -c "cd /tests && PGHOST=postgres PGPORT=5432 PGUSER=$$POSTGRES_USER PGDATABASE=$$POSTGRES_DB PGPASSWORD=$$POSTGRES_PASSWORD pg_prove --verbose $(TEST)"

## Backup and restore (for development)
backup-db: ## Create a database dump
	@echo "$(BLUE)💾 Creating database backup...$(NC)"
	@mkdir -p backups
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres pg_dump -U $(POSTGRES_USER) $(POSTGRES_DB) > ../backups/backup_$$(date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)✅ Backup created in backups/ directory$(NC)"

## Performance and monitoring
analyze: ## Run database analysis
	@echo "$(BLUE)📊 Running database analysis...$(NC)"
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "\
		SELECT schemaname, tablename, n_tup_ins, n_tup_del, n_live_tup, n_dead_tup \
		FROM pg_stat_user_tables ORDER BY n_live_tup DESC;"

size: ## Show database size information
	@echo "$(BLUE)📏 Database size information:$(NC)"
	@cd $(DOCKER_DIR) && docker-compose exec -T postgres psql -U $(POSTGRES_USER) -d $(POSTGRES_DB) -c "\
		SELECT \
			schemaname||'.'||tablename as table_name, \
			pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size \
		FROM pg_tables WHERE schemaname = '$(SCHEMA_NAME)' \
		ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;"

## Quick commands for different scenarios
quick-test: clean build test ## Quick test (clean + build + test)

smoke-test: ## Quick smoke test to verify basic functionality
	@echo "$(BLUE)💨 Running smoke test...$(NC)"
	@$(MAKE) up
	@$(MAKE) verify
	@$(MAKE) down
	@echo "$(GREEN)✅ Smoke test passed$(NC)"
