# ADR 001: DuckDB as the Local OLAP Engine

## Context

The project needed an analytical engine to process data from the object store with a focus on local performance, low operating cost, and reproducible development.

## Decision

Use DuckDB as the analytical engine. Its in-process execution model, support for analytical SQL, and ability to read data files directly fit the local demonstration architecture. DuckDB integrates with both Python and dbt.

## Consequences

### Benefits

- No dedicated database server is required for local development.
- Analytical queries run directly in the host process.
- The engine integrates with the existing Python and dbt workflow.

### Trade-offs

- Concurrent writes are limited compared with a server database.
- Compute and storage remain tied to the local environment.
- Broader use requires an explicit backup and database file versioning strategy.
