FROM mcr.microsoft.com/mssql/server:2025-latest

USER root

ENV DEBIAN_FRONTEND=noninteractive

COPY certs/localhost.ca.crt /usr/local/share/ca-certificates/localhost.ca.crt
COPY certs/localhost.crt /usr/local/share/ca-certificates/localhost.crt
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && update-ca-certificates \
    && mkdir -p /var/opt/mssql/security/ca-certificates \
    && cp /usr/local/share/ca-certificates/localhost.ca.crt /var/opt/mssql/security/ca-certificates/localhost.ca.crt \
    && cp /usr/local/share/ca-certificates/localhost.crt /var/opt/mssql/security/ca-certificates/localhost.crt \
    && chown -R mssql:mssql /var/opt/mssql/security \
    && rm -rf /var/lib/apt/lists/*

USER mssql
