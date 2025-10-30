# Use the base Ubuntu image
FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

# Set environment variables
ENV HUGO_ENVIRONMENT=development
ENV HUGO_ENV=development

# Install system dependencies
RUN apt-get update && apt-get install -y \
    wget \
    curl \
    git \
    && rm -rf /var/lib/apt/lists/*

# Install Vale for prose linting
ARG VALE_VERSION=3.12.0
RUN wget -O vale.tar.gz "https://github.com/errata-ai/vale/releases/download/v${VALE_VERSION}/vale_${VALE_VERSION}_Linux_$(dpkg --print-architecture | sed 's/amd64/64-bit/').tar.gz" \
    && tar -xzf vale.tar.gz -C /usr/local/bin vale \
    && rm vale.tar.gz

# Install Node.js (version 22.20.0)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y nodejs

# Install Go (version 1.25.1)
ARG GO_VERSION=1.25.1
RUN wget -O go.tar.gz "https://golang.org/dl/go${GO_VERSION}.linux-$(dpkg --print-architecture).tar.gz" \
    && tar -C /usr/local -xzf go.tar.gz \
    && rm go.tar.gz
ENV PATH="/usr/local/go/bin:${PATH}"

# Install Hugo (version 0.151.0 extended)
ARG HUGO_VERSION=0.151.0
RUN wget -O hugo.tar.gz "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-$(dpkg --print-architecture).tar.gz" \
    && tar -xzf hugo.tar.gz -C /usr/local/bin hugo \
    && rm hugo.tar.gz

# Install markdownlint-cli2 globally
RUN npm install -g markdownlint-cli2@0.18.1

# Create cache directory and set permissions
RUN mkdir -p /home/vscode/.cache \
    && chown -R vscode:vscode /home/vscode/.cache

# Switch to vscode user
USER vscode
