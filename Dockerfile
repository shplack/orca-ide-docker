ARG BASE_IMAGE=ubuntu
ARG BASE_TAG=latest

FROM ${BASE_IMAGE}:${BASE_TAG}

LABEL org.opencontainers.image.source="https://github.com/shplack/orca-ide-docker" \
      org.opencontainers.image.description="Orca IDE headless server"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG ORCA_IDE_VERSION=1.4.279
ARG GITHUB_CLI_VERSION=2.106.0

ADD https://github.com/stablyai/orca/releases/download/v${ORCA_IDE_VERSION}/orca-ide_${ORCA_IDE_VERSION}_amd64.deb /tmp/orca-ide.deb
ADD https://github.com/cli/cli/releases/download/v${GITHUB_CLI_VERSION}/gh_${GITHUB_CLI_VERSION}_linux_amd64.deb /tmp/gh.deb

RUN export DEBIAN_FRONTEND=noninteractive \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git iproute2 lsof unzip zip xz-utils /tmp/orca-ide.deb /tmp/gh.deb \
    && rm -f /tmp/orca-ide.deb /tmp/gh.deb \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

ENV HOME=/orca
ENV WORKSPACES_DIR=${HOME}/workspaces
ENV PATH=${HOME}/.local/bin:${PATH}

RUN curl -fsSL https://aka.ms/InstallAzureCLIDeb | bash \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p "${WORKSPACES_DIR}" && chmod -R 777 "${HOME}"

COPY --chmod=755 entrypoint.sh /entrypoint.sh

WORKDIR ${HOME}

ARG NVM_VERSION=0.41.0
ARG NODE_VERSION=--lts

RUN export NVM_DIR=/opt/nvm \
    && mkdir -p "${NVM_DIR}" \
    && curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/v${NVM_VERSION}/install.sh" \
    | PROFILE=/dev/null bash \
    && source "${NVM_DIR}/nvm.sh" \
    && nvm install "${NODE_VERSION}" \
    && node_bin="$(dirname "$(command -v node)")" \
    && ln -s "${node_bin}/node" /usr/local/bin/node \
    && ln -s "${node_bin}/npm" /usr/local/bin/npm \
    && ln -s "${node_bin}/npx" /usr/local/bin/npx \
    && printf '\nexport NVM_DIR="${NVM_DIR:-${HOME}/.nvm}"\n. /opt/nvm/nvm.sh --no-use\n' >> /etc/bash.bashrc

ENV ORCA_IDE_PORT=6768
ENV ORCA_IDE_PAIRING_ADDRESS=ws://localhost:${ORCA_IDE_PORT}

EXPOSE ${ORCA_IDE_PORT}
ENTRYPOINT ["/entrypoint.sh"]
