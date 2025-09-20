# Use official Perl image with PostgreSQL support
FROM perl:5.38-slim

# Install system dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    libpq-dev \
    postgresql-client \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install cpanm using package manager
RUN apt-get update && apt-get install -y cpanminus && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy dependency files first for better layer caching
COPY cpanfile ./

# Install Perl dependencies
RUN cpanm --installdeps . --notest

# Copy application code
COPY . .

# Create entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Expose port
EXPOSE 8080

# Set environment variables
ENV PERL5LIB=/app/lib
ENV MOJO_MODE=production

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8080/health || exit 1

# Use entrypoint script
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

# Default command
CMD ["perl", "messaging_service.pl", "daemon", "-l", "http://*:8080"]