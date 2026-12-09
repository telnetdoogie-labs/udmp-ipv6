# Disposable Debian test environment; ip, ip6tables and logger are mocked inside it.
FROM debian:trixie-slim
RUN touch /etc/udmp-ipv6-test-image
WORKDIR /workspace
ENV UDMP_MOCK_CONTAINER=1
CMD ["bash", "tests/run.sh"]
