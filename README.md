# PostgreSQL CI with pgTAP and PostGIS

A comprehensive Docker-based setup for PostgreSQL database testing with pgTAP and PostGIS extensions, supporting multiple PostgreSQL versions (15, 16, 17, 18).

## Features

- 🐘 **Multi-version PostgreSQL support** (15, 16, 17, 18)
- 🧪 **pgTAP testing framework** for database unit tests
- 🗺️ **PostGIS** for spatial database functionality
- 🐍 **Python script** for SQL file processing with placeholder replacement
- 🔄 **GitHub Actions CI/CD** workflow
- 🐳 **Docker containerization** for consistent environments

## Quick Start

### Using Make (Recommended)

1. **Clone and setup:**
   ```bash
   git clone <your-repo>
   cd postgresql-ci
   ```

2. **See all available commands:**
   ```bash
   make help
   ```

3. **Run with default settings (PostgreSQL 16, public schema):**
   ```bash
   make test
   ```

4. **Run with specific PostgreSQL version:**
   ```bash
   make test PG_VERSION=17 SCHEMA_NAME=myschema
   ```

5. **Clean up:**
   ```bash
   make clean
   ```

### Alternative: Using Scripts

If you prefer the original script approach:
```bash
./scripts/run-local.sh -v 17 -s myschema
```

### Directory Structure

```
postgresql-ci/
├── docker/
│   ├── Dockerfile              # Multi-version PostgreSQL + pgTAP + PostGIS
│   ├── docker-compose.yml      # Service orchestration
│   ├── init-db.sh             # Database initialization script
│   └── process-sql.py         # SQL file processor with replacements
├── sql/                       # Your SQL files (DDL, DML, etc.)
├── tests/                     # pgTAP test files
├── scripts/
│   └── run-local.sh          # Local development helper
└── .github/workflows/
    └── test.yml              # CI/CD workflow
```

## SQL File Processing

The Python script `process-sql.py` replaces placeholders in your SQL files:

- `SCHEMA_NAME` → Environment variable value (default: `public`)
- `DATABASE_NAME` → Environment variable value (default: `testdb`)
- `DB_USER` → Environment variable value (default: `postgres`)

### Example SQL file:
```sql
-- sql/01-ddl.sql
CREATE SCHEMA IF NOT EXISTS SCHEMA_NAME;

CREATE TABLE SCHEMA_NAME.users (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    location GEOMETRY(POINT, 4326)
);
```

This becomes:
```sql
CREATE SCHEMA IF NOT EXISTS public;

CREATE TABLE public.users (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    location GEOMETRY(POINT, 4326)
);
```

## Writing pgTAP Tests

Create test files in the `tests/` directory:

```sql
-- tests/my-test.sql
BEGIN;

SELECT plan(3);

-- Test table existence
SELECT has_table('public', 'users', 'users table should exist');

-- Test PostGIS functionality
SELECT ok(
    ST_AsText(ST_GeomFromText('POINT(0 0)')) = 'POINT(0 0)',
    'PostGIS should work correctly'
);

-- Test data
SELECT is(
    (SELECT COUNT(*) FROM public.users)::INTEGER,
    0,
    'users table should be empty initially'
);

SELECT finish();

ROLLBACK;
```

## Configuration

### Environment Variables

Set these in your environment or modify the defaults:

```bash
export SCHEMA_NAME="myschema"
export POSTGRES_DB="mydb"
export POSTGRES_USER="myuser"
export POSTGRES_PASSWORD="mypassword"
```

### PostgreSQL Versions

Supported versions: 15, 16, 17, 18

Change version in:
- `docker-compose.yml` (build args)
- Local script: `./scripts/run-local.sh -v 17`
- CI: Matrix strategy in `.github/workflows/test.yml`

## CI/CD

The GitHub Actions workflow automatically:

1. Tests against all PostgreSQL versions (15, 16, 17, 18)
2. Builds custom Docker images
3. Initializes database with your SQL files
4. Runs all pgTAP tests
5. Reports results

## Commands

### Make Commands (Recommended)

**Basic Usage:**
```bash
make help              # Show all available commands
make test              # Run full test suite with pg_prove (build + test)
make test-prove        # Run tests with pg_prove (TAP format)
make test-prove-pretty # Run tests with pg_prove (pretty format)
make test-psql         # Run tests with psql (legacy method)
make test-only         # Run tests without rebuilding
make up                # Start database only
make down              # Stop containers
make clean             # Stop and remove volumes
```

**Version Management:**
```bash
make test PG_VERSION=17                    # Test with PostgreSQL 17
make build-17                              # Build PostgreSQL 17 image
make test-all-versions                     # Test all versions (15,16,17,18)
```

**Development:**
```bash
make dev-up            # Start development environment
make connect           # Connect to database
make logs              # View container logs
make verify            # Verify database setup
make reset-db          # Reset database with fresh data
```

**CI/CD:**
```bash
make ci-test PG_VERSION=16                 # Run CI tests for specific version
make ci-test-all                           # Run CI tests for all versions
make smoke-test                            # Quick verification test
```

**Database Management:**
```bash
make backup-db         # Create database backup
make analyze           # Run database analysis
make size              # Show database size info
make shell             # Get shell access to container
```

**Testing with pg_prove:**
```bash
make test-prove-single TEST=01-basic-tests.sql # Run single test with pg_prove
make test-prove                                 # Run all tests with TAP format
make test-prove-pretty                         # Run tests with pretty output
make test-verbose                              # Run tests with detailed output
```

**Validation:**
```bash
make check-sql         # Check SQL files for issues
make check-tests       # Validate pgTAP test files
```

### Legacy Script Commands
```bash
# For those who prefer the original script approach
./scripts/run-local.sh -v 17 -s myschema
```

### Direct Docker Commands
```bash
cd docker

# Build for specific PostgreSQL version
docker-compose build --build-arg PG_VERSION=17

# Start database only
docker-compose up -d postgres

# Run tests
docker-compose up test-runner

# Connect to database
docker-compose exec postgres psql -U postgres -d testdb

# View logs
docker-compose logs

# Clean up
docker-compose down -v
```

## Troubleshooting

### Common Issues

1. **Permission denied for scripts:**
   ```bash
   chmod +x scripts/run-local.sh
   ```

2. **Docker build fails:**
   ```bash
   docker system prune -a
   cd docker && docker-compose build --no-cache
   ```

3. **Tests fail:**
   ```bash
   # Check database logs
   docker-compose logs postgres
   
   # Connect manually to debug
   docker-compose exec postgres psql -U postgres -d testdb
   ```

4. **SQL processing issues:**
   ```bash
   # Test Python script manually
   cd docker
   python3 process-sql.py ../sql /tmp/output
   ```

### Debugging

```bash
# Check database setup
docker-compose exec postgres psql -U postgres -d testdb -c "\\dx"

# Verify extensions
docker-compose exec postgres psql -U postgres -d testdb -c "SELECT * FROM pg_extension;"

# Check processed SQL files
docker-compose exec postgres ls -la /sql-processed/
```

## Extensions

- **PostGIS**: Spatial database functionality
- **pgTAP**: Database testing framework
- **PostGIS Topology**: Advanced spatial operations

All extensions are automatically installed and configured.
