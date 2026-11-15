ARG BASE_IMAGE_NAME="kinoite"
ARG BASE_IMAGE_VARIANT="main"
ARG BASE_IMAGE_FEDORA_MAJOR_VERSION="45"
ARG BASE_IMAGE_RESOLVED="ghcr.io/ublue-os/${BASE_IMAGE_NAME}-${BASE_IMAGE_VARIANT}"

## Common stage shared by every target below. It deliberately does NOT run
## `ostree container commit`, so each final target can finish the image itself.
FROM ${BASE_IMAGE_RESOLVED}:${BASE_IMAGE_FEDORA_MAJOR_VERSION} AS base

## Other possible base images include:
# FROM ghcr.io/ublue-os/bazzite:latest
# FROM ghcr.io/ublue-os/bluefin-nvidia:stable
#
# ... and so on, here are more base images
# Universal Blue Images: https://github.com/orgs/ublue-os/packages
# Fedora base image: quay.io/fedora/fedora-bootc:41
# CentOS base images: quay.io/centos-bootc/centos-bootc:stream10

### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.

COPY build.sh /tmp/build.sh
COPY /rootfs/. /

## Prebuilt NVIDIA driver + kernel module RPMs, built against the same kernel as
## the base image above. Only the `nvidia` target depends on this stage, so the
## plain `default` build never downloads it.
FROM ghcr.io/ublue-os/akmods-nvidia-open:main-${BASE_IMAGE_FEDORA_MAJOR_VERSION} AS nvidia-akmods

## NVIDIA variant. Build with: --target nvidia
FROM base AS nvidia

ARG BASE_IMAGE_NAME="kinoite"

RUN --mount=type=bind,from=nvidia-akmods,source=/rpms,target=/tmp/akmods-rpms \
    export ENABLE_NVIDIA=1 && \
    mkdir -p /var/lib/alternatives && \
    /tmp/build.sh && \
    ostree container commit

## Non-NVIDIA variant. Declared last, so a plain `podman build .` produces this
## image. Build with: --target default
FROM base AS default

ARG BASE_IMAGE_NAME="kinoite"

RUN mkdir -p /var/lib/alternatives && \
    /tmp/build.sh && \
    ostree container commit
