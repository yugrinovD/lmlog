# syntax=docker/dockerfile:1
FROM python:3.15.3-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1
WORKDIR /build

ARG INSTALL_SERVE=false

COPY pyproject.toml README.md ./
COPY src ./src

RUN pip install --no-cache-dir --upgrade pip setuptools wheel \
    && if [ "$INSTALL_SERVE" = "true" ]; then \
         pip wheel --no-cache-dir --wheel-dir /wheels ".[serve]"; \
       else \
         pip wheel --no-cache-dir --wheel-dir /wheels .; \
       fi


FROM python:3.15.3-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc AS runtime

ENV PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN groupadd --gid 10001 lmlog \
    && useradd --uid 10001 --gid 10001 --create-home lmlog \
    && mkdir -p /data/logs /state /serve \
    && chown -R lmlog:lmlog /data /state /serve

COPY --from=builder /wheels /wheels
RUN pip install --no-cache-dir /wheels/*.whl && rm -rf /wheels

USER lmlog
WORKDIR /data

ENTRYPOINT ["lmlog"]
CMD ["--help"]
