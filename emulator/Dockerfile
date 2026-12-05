FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal

ARG TARGETARCH
ARG EMULATOR_VERSION=1.0.1046

RUN set -eux; \
    case "$TARGETARCH" in amd64) arch=x86_64 ;; arm64) arch=aarch64 ;; *) exit 1 ;; esac; \
    curl -fsSL --retry 3 "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/aws-emulator-${EMULATOR_VERSION}-1-${arch}.rpm" -o /tmp/aws-emulator.rpm; \
    rpm -i /tmp/aws-emulator.rpm; \
    rm /tmp/aws-emulator.rpm; \
    mkdir -p /home/emulator; \
    chown 1000:1000 /home/emulator

USER 1000:1000
ENV HOME=/home/emulator EMULATOR_BIND_ADDRESS=0.0.0.0
ENTRYPOINT ["aws-emulator"]
