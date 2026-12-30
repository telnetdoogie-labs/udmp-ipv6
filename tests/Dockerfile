# Disposable Debian test environment; ip, ip6tables and logger are mocked inside it.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
RUN touch /etc/udmp-ipv6-test-image
WORKDIR /workspace
ENV UDMP_MOCK_CONTAINER=1
CMD ["bash", "tests/run.sh"]
