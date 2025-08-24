#!/usr/bin/env python3
"""
SQL file processor for PostgreSQL database initialization.
Replaces placeholders like SCHEMA_NAME with actual values.
"""

import os
import sys
import re
import argparse
from pathlib import Path
from typing import Dict, List


def process_sql_file(input_file: Path, output_file: Path, replacements: Dict[str, str]) -> None:
    """Process a single SQL file with replacements."""
    try:
        with open(input_file, 'r', encoding='utf-8') as f:
            content = f.read()
        
        # Apply replacements
        for placeholder, value in replacements.items():
            content = content.replace(placeholder, value)
        
        # Ensure output directory exists
        output_file.parent.mkdir(parents=True, exist_ok=True)
        
        with open(output_file, 'w', encoding='utf-8') as f:
            f.write(content)
        
        print(f"Processed: {input_file} -> {output_file}")
    
    except Exception as e:
        print(f"Error processing {input_file}: {e}", file=sys.stderr)
        sys.exit(1)


def get_replacements() -> Dict[str, str]:
    """Get replacement values from environment variables."""
    return {
        'SCHEMA_NAME': os.getenv('SCHEMA_NAME', 'public'),
        'DATABASE_NAME': os.getenv('POSTGRES_DB', 'testdb'),
        'DB_USER': os.getenv('POSTGRES_USER', 'postgres'),
        # Add more replacements as needed
    }


def main():
    parser = argparse.ArgumentParser(description='Process SQL files with placeholder replacements')
    parser.add_argument('input_dir', type=Path, help='Input directory containing SQL files')
    parser.add_argument('output_dir', type=Path, help='Output directory for processed SQL files')
    parser.add_argument('--pattern', default='*.sql', help='File pattern to process (default: *.sql)')
    
    args = parser.parse_args()
    
    if not args.input_dir.exists():
        print(f"Error: Input directory {args.input_dir} does not exist", file=sys.stderr)
        sys.exit(1)
    
    # Get replacements from environment
    replacements = get_replacements()
    print(f"Using replacements: {replacements}")
    
    # Find all SQL files recursively
    sql_files = sorted(args.input_dir.rglob(args.pattern))
    
    if not sql_files:
        print(f"No SQL files found in {args.input_dir} matching pattern {args.pattern}")
        return
    
    print(f"Found {len(sql_files)} SQL files to process")
    
    # Process each file, maintaining directory structure
    for sql_file in sql_files:
        # Calculate relative path to maintain directory structure
        relative_path = sql_file.relative_to(args.input_dir)
        output_file = args.output_dir / relative_path
        process_sql_file(sql_file, output_file, replacements)
    
    print(f"Successfully processed {len(sql_files)} files")


if __name__ == '__main__':
    main()
