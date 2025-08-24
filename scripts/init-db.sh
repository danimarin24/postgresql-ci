#!/bin/bash
set -e

# PostgreSQL initialization script with pgTAP and PostGIS
# This script runs during database initialization

echo "Starting database initialization..."

# Enable PostGIS and pgTAP extensions
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- Enable extensions
    CREATE EXTENSION IF NOT EXISTS postgis;
    CREATE EXTENSION IF NOT EXISTS postgis_topology;
    CREATE EXTENSION IF NOT EXISTS pgtap;
    
    -- Display installed extensions
    SELECT name, default_version, installed_version 
    FROM pg_available_extensions 
    WHERE name IN ('postgis', 'postgis_topology', 'pgtap')
    ORDER BY name;
EOSQL

# Process SQL files with Python script if they exist
if [ -d "/sql" ] && [ "$(ls -A /sql 2>/dev/null)" ]; then
    echo "Processing SQL files..."
    
    # Run Python script to process SQL files
    python3 /scripts/process-sql.py /sql /sql-processed
    
    # Execute processed SQL files in order
    # First execute files in root SQL directory
    for sql_file in /sql-processed/*.sql; do
        if [ -f "$sql_file" ]; then
            echo "Executing: $(basename $sql_file)"
            psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$sql_file"
        fi
    done
    
    # Then execute migration files in order
    if [ -d "/sql-processed/migrations" ]; then
        for sql_file in /sql-processed/migrations/*.sql; do
            if [ -f "$sql_file" ]; then
                echo "Executing migration: $(basename $sql_file)"
                psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -f "$sql_file"
            fi
        done
    fi
    
    echo "Database initialization completed successfully!"
else
    echo "No SQL files found in /sql directory"
fi

# Verify setup
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- Verify PostGIS installation
    SELECT PostGIS_Version();
    
    -- Verify pgTAP installation
    SELECT * FROM plan(1);
    SELECT pass('pgTAP is working!');
    SELECT * FROM finish();
EOSQL

echo "Database setup verification completed!"
