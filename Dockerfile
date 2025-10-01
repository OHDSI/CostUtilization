# syntax=docker/dockerfile:1

# Stage 1: Builder
# Use a minimal, stable R base image
ARG R_VERSION=4.4.1
FROM rocker/r-ver:${R_VERSION} as builder

# Install system dependencies required for OHDSI (Java, SSL, XML, ODBC)
# hadolint ignore=DL3008
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jdk \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    unixodbc-dev \
    qpdf \
    && R CMD javareconf \
    && rm -rf /var/lib/apt/lists/*

# Install renv
# hadolint ignore=DL3059
RUN R -e "install.packages('renv', repos = 'https://cloud.r-project.org')"

WORKDIR /workspace

# Copy only the necessary files for dependency resolution to leverage caching
COPY renv.lock renv.lock
COPY .Rprofile .Rprofile

# Restore the R environment from the lockfile
RUN R -e "renv::restore()"

# Stage 2: Runtime
FROM rocker/r-ver:${R_VERSION} as runtime

# Repeat system dependencies installation (must be present in final image)
# hadolint ignore=DL3008
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-17-jdk \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    unixodbc-dev \
    qpdf \
    && R CMD javareconf \
    && rm -rf /var/lib/apt/lists/*

# The 'rstudio' user (UID 1000) is pre-configured in rocker images and is non-root.
USER rstudio
WORKDIR /home/rstudio/app

# Copy the installed R library and activation scripts from the builder stage
# Ensure correct ownership for the non-root user
COPY --from=builder --chown=rstudio:rstudio /workspace/renv/library/ renv/library/
COPY --from=builder --chown=rstudio:rstudio /workspace/.Rprofile .Rprofile

# Copy the package source code
COPY --chown=rstudio:rstudio . .

# Default command
CMD ["R"]