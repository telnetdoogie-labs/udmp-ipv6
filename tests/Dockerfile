# Disposable Debian test environment; ip, ip6tables and logger are mocked inside it.
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
RUN touch /etc/udmp-ipv6-test-image
WORKDIR /workspace
ENV UDMP_MOCK_CONTAINER=1
CMD ["bash", "tests/run.sh"]
