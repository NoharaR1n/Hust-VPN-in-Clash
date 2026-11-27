ARG EASYCONNECT_IMAGE=hagb/docker-easyconnect:7.6.7
FROM ${EASYCONNECT_IMAGE}

LABEL org.opencontainers.image.title="easyconnect-socks" \
      org.opencontainers.image.description="Run Sangfor EasyConnect in an isolated Docker container and expose it as a local SOCKS5 proxy." \
      org.opencontainers.image.source="https://github.com/your-name/easyconnect-socks"

COPY docker/entrypoint.sh /usr/local/bin/easyconnect-socks-entrypoint.sh
COPY docker/healthcheck.sh /usr/local/bin/easyconnect-socks-healthcheck.sh
RUN chmod +x /usr/local/bin/easyconnect-socks-entrypoint.sh /usr/local/bin/easyconnect-socks-healthcheck.sh

ENTRYPOINT ["/usr/local/bin/easyconnect-socks-entrypoint.sh"]
CMD []

HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=3 \
  CMD ["/usr/local/bin/easyconnect-socks-healthcheck.sh"]
