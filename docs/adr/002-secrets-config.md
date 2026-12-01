# ADR 002: Secrets and Environment Configuration

## Context

MinIO credentials and service endpoints should not be hard-coded in application code. Local setup should remain straightforward while allowing CI to receive configuration through the CI provider.

## Decision

Read runtime configuration from environment variables. Use .env.example as the template for local .env files, and use dbt env_var expressions for dbt profile settings. Keep .env out of version control. Configure CI credentials as repository secrets when a workflow requires them.

## Consequences

### Benefits

- Credentials are separated from application code.
- Local configuration can be adjusted without editing source files.
- The same environment variable interface can be used locally and in CI.

### Trade-offs

- Each environment must be configured before execution.
- Missing or inconsistent variables can cause startup or pipeline failures.
- CI fallback credentials are for ephemeral demonstration services only and must not be reused outside CI.
