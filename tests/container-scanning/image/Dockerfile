# An invented image, with nothing in it but what Trivy reads. The packages borrow the names and old
# versions of real ones, since Trivy's own database has to match them.
FROM scratch
COPY os-release /etc/os-release
COPY debian_version /etc/debian_version
COPY status /var/lib/dpkg/status
ARG VARIANT=one
LABEL variant=$VARIANT
