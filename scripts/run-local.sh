#!/bin/bash
set -e

# Local development script for PostgreSQL CI
# This script helps you test the setup locally

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DOCKER_DIR="$PROJECT_ROOT/docker"

echo "🐘 PostgreSQL CI Local Runner"
echo "=============================="

# Function to clean up
cleanup() {
    echo "🧹 Cleaning up..."
    cd "$DOCKER_DIR"
    docker-compose down -v 2>/dev/null || true
}

# Set trap for cleanup on exit
trap cleanup EXIT

# Function to show usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -v, --version PG_VERSION   PostgreSQL version (15, 16, 17, 18) [default: 16]"
    echo "  -s, --schema SCHEMA_NAME   Schema name for replacements [default: public]"
    echo "  -t, --test-only           Run tests only (skip database setup)"
    echo "  -c, --clean              Clean up and exit"
    echo "  -h, --help               Show this help"
    echo ""
    echo "Examples:"
    echo "  $0                       # Run with PostgreSQL 16 and public schema"
    echo "  $0 -v 17 -s myschema    # Run with PostgreSQL 17 and myschema"
    echo "  $0 -t                    # Run tests only"
    echo "  $0 -c                    # Clean up containers"
}

# Parse command line arguments
PG_VERSION=16
SCHEMA_NAME=public
TEST_ONLY=false
CLEAN_ONLY=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--version)
            PG_VERSION="$2"
            shift 2
            ;;
        -s|--schema)
            SCHEMA_NAME="$2"
            shift 2
            ;;
        -t|--test-only)
            TEST_ONLY=true
            shift
            ;;
        -c|--clean)
            CLEAN_ONLY=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Validate PostgreSQL version
if [[ ! "$PG_VERSION" =~ ^(15|16|17|18)$ ]]; then
    echo "❌ Error: Invalid PostgreSQL version '$PG_VERSION'. Must be 15, 16, 17, or 18."
    exit 1
fi

# Clean up if requested
if [ "$CLEAN_ONLY" = true ]; then
    cleanup
    echo "✅ Cleanup completed!"
    exit 0
fi

# Change to docker directory
cd "$DOCKER_DIR"

# Set environment variables
export SCHEMA_NAME="$SCHEMA_NAME"
export PG_VERSION="$PG_VERSION"

echo "📋 Configuration:"
echo "  PostgreSQL Version: $PG_VERSION"
echo "  Schema Name: $SCHEMA_NAME"
echo "  Test Only: $TEST_ONLY"
echo ""

if [ "$TEST_ONLY" = false ]; then
    echo "🔨 Building PostgreSQL $PG_VERSION container..."
    docker-compose build --build-arg PG_VERSION="$PG_VERSION"

    echo "🚀 Starting PostgreSQL container..."
    docker-compose up -d postgres

    echo "⏳ Waiting for PostgreSQL to be ready..."
    # Use a loop instead of timeout (which doesn't exist on macOS by default)
    for i in {1..30}; do
        if docker-compose exec -T postgres pg_isready -U postgres -d testdb 2>/dev/null; then
            echo "✅ PostgreSQL is ready!"
            break
        fi
        echo "Waiting... ($i/30)"
        sleep 2
        if [ $i -eq 30 ]; then
            echo "❌ Timeout waiting for PostgreSQL"
            docker-compose logs postgres
            exit 1
        fi
    done
    echo ""

    echo "🔍 Verifying database setup..."
    docker-compose exec -T postgres psql -U postgres -d testdb -c "SELECT version();"
    echo ""
    docker-compose exec -T postgres psql -U postgres -d testdb -c "SELECT PostGIS_Version();"
    echo ""
    docker-compose exec -T postgres psql -U postgres -d testdb -c "SELECT extname, extversion FROM pg_extension WHERE extname IN ('postgis', 'pgtap') ORDER BY extname;"
    echo ""
fi

echo "🧪 Running pgTAP tests..."
if docker-compose up --exit-code-from test-runner test-runner; then
    echo ""
    echo "🎉 All tests passed!"
else
    echo ""
    echo "❌ Some tests failed. Check the output above for details."
    echo ""
    echo "🔍 Container logs:"
    docker-compose logs
    exit 1
fi

echo ""
echo "🏁 Completed successfully!"
echo ""
echo "💡 Useful commands:"
echo "  Connect to database: docker-compose exec postgres psql -U postgres -d testdb"
echo "  View logs: docker-compose logs"
echo "  Stop services: docker-compose down"
echo "  Clean up: $0 -c"
