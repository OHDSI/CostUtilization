# CI/CD Strategy for OHDSI R Repository (HADES Compliant)

This document outlines the Continuous Integration and Continuous Deployment (CI/CD) strategy implemented for this R repository. It adheres strictly to OHDSI's HADES conventions, modern DevOps best practices, security requirements, and efficiency goals.

## 1. Technology Stack

*   **Platform:** GitHub Actions
*   **Language:** R
*   **Dependency Management:** `renv` (Ensures reproducibility as required by HADES).
*   **Code Quality:**
    *   `pre-commit` framework.
    *   `styler` (R formatting, Tidyverse style).
    *   `roxygen2` (Documentation sync).
    *   Hadolint (Dockerfile linting).
*   **Testing:** `R CMD check` using `testthat` (via `r-lib/actions`).
*   **Coverage:** `covr` and Codecov (integrated via `r-lib/actions`).
*   **Containerization:** Docker (Multi-stage, `rocker/r-ver` base).
*   **Security Scanning:** Trivy.

## 2. Foundational Improvements

1.  **Comprehensive Pre-Commit Hooks (`.pre-commit-config.yaml`):** Implemented a robust configuration integrating R-specific hooks (`styler`, `roxygenize`, `renv-activated`) alongside standard repository hygiene. All hooks are pinned by SHA for security.
2.  **Optimized, Multi-Stage Dockerfile:** A multi-stage Dockerfile was implemented for efficiency and security.
    *   The `builder` stage restores the R environment using `renv.lock` for optimal caching.
    *   The `runtime` stage is lean, copying only the necessary libraries.
    *   It includes essential OHDSI system dependencies (e.g., Java 17, ODBC).
    *   **Security:** The final image runs as a non-root user (`rstudio`).
3.  **`.dockerignore`:** Optimized to minimize the Docker build context.

## 3. Workflow Architecture

The pipeline uses a structured Lint -> Test approach for fast feedback and efficiency.

### R-CMD-check.yaml

1.  **Job: `lint`**
    *   Runs first on `ubuntu-latest`.
    *   **R-Specific Handling:** This job explicitly sets up the R environment, installs necessary R packages (`styler`, `roxygen2`, `precommit`), and installs the Python `pre-commit` tool itself before execution. This ensures R-specific hooks run correctly in CI.
2.  **Job: `R-CMD-check`**
    *   Depends on `lint` success.
    *   **Matrix Strategy:** Tests the package across Ubuntu, macOS, and Windows (R release) to ensure cross-platform compatibility.
    *   **Setup:** Configures R and essential dependencies like Java 17.
    *   **Efficiency:** Uses `r-lib/actions/setup-r-dependencies` which leverages `renv` caching for fast dependency installation.
    *   **HADES Compliance:** Executes `R CMD check --as-cran` and is configured with `error-on: 'warning'`.

### docker.yml

1.  **Authentication:** Logs into GitHub Container Registry (GHCR).
2.  **Build and Cache:** Uses Docker Buildx and GitHub Actions cache (`type=gha,mode=max`) for efficient layer caching.
3.  **Strategy:** On Pull Requests, the image is built and loaded locally (`load: true`) for scanning, but not pushed. On pushes to main branches, the image is pushed to GHCR.
4.  **Scanning:** (See Security Measures).

## 4. Testing and Coverage Strategy

Testing relies on `R CMD check`. Code coverage is calculated on the Ubuntu runner using `covr` and reported to Codecov (handled automatically by `r-lib/actions/check-r-package`), supporting the HADES requirement for high test coverage.

## 5. Security Measures Implemented

*   **Principle of Least Privilege (PoLP):** All workflows default to `contents: read`. Elevated permissions (e.g., `packages: write`, `security-events: write`) are granted explicitly only where required.
*   **SHA Pinning (Strict):** All third-party GitHub Actions and all pre-commit hooks are pinned to their full commit SHA.
*   **Vulnerability Scanning (Trivy):** The Docker workflow scans the image and is configured to fail the build (`exit-code: '1'`) on `CRITICAL` or `HIGH` severity vulnerabilities. Results are uploaded to the GitHub Security tab (SARIF format).
*   **Non-Root Container:** The Docker image runs as the non-root `rstudio` user.

## 6. Validation Strategy

The implementation adheres to the quality standards defined in the `.pre-commit-config.yaml`. All generated configuration files (YAML, Dockerfile) were meticulously formatted to ensure strict compliance with syntax rules, formatting standards (no trailing whitespace, single EOF newline), and repository hygiene requirements.