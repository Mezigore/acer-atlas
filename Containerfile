# Acer Atlas (Bazzite/SteamOS): Bazzite Deck with the Acer Predator Atlas 8 support built in.
# BASE_TAG: stable or testing (Bazzite's own channels).
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-deck
ARG BASE_TAG=stable
# Fedora release of the base image (checked in build.sh)
ARG FEDORA_RELEASE=45

FROM scratch AS ctx
COPY build_files /
COPY stack.env /stack.env
COPY kernel /kernel
COPY patches /patches
COPY system_files /system_files

# Every builder starts from the base image itself: same kernel headers and libraries as the result
FROM ${BASE_IMAGE}:${BASE_TAG} AS builder
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/builder-deps.sh

FROM builder AS kmods
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/build-kmods.sh

FROM builder AS daemons
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/build-daemons.sh

FROM builder AS mesa
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/build-mesa.sh

# mangoapp: plain Fedora of the base image's release (Bazzite excludes the Fedora Mesa packages GLFW needs)
FROM registry.fedoraproject.org/fedora:${FEDORA_RELEASE} AS mangoapp
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/build-mangoapp.sh

FROM builder AS decky
RUN --mount=type=bind,from=ctx,source=/,target=/ctx /ctx/fetch-decky.sh

FROM ${BASE_IMAGE}:${BASE_TAG}
RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=bind,from=kmods,source=/out,target=/stage/kmods \
    --mount=type=bind,from=daemons,source=/out,target=/stage/daemons \
    --mount=type=bind,from=mesa,source=/out,target=/stage/mesa \
    --mount=type=bind,from=mangoapp,source=/out,target=/stage/mangoapp \
    --mount=type=bind,from=decky,source=/out,target=/stage/decky \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN bootc container lint
