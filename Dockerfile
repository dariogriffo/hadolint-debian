FROM debian:bookworm

ARG hadolint_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG hadolint_RELEASE

RUN mkdir -p /output/usr/bin
RUN mkdir -p /output/usr/share/doc/hadolint
RUN mkdir -p /output/DEBIAN

# Upstream's static binary, byte for byte (verified against its checksums in
# build_debian.sh).
COPY ${hadolint_RELEASE}/hadolint /output/usr/bin/hadolint

# Completions generated from the binary and upstream's ThirdPartyNotices.txt,
# staged by build_debian.sh.
COPY extras/usr/share /output/usr/share
COPY extras/ThirdPartyNotices.txt /output/usr/share/doc/hadolint/

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/hadolint/
COPY output/changelog.Debian /output/usr/share/doc/hadolint/
COPY output/README.md /output/usr/share/doc/hadolint/

# COPY keeps the host's file modes; normalise them (a 002 umask would leave
# group-writable files), then restore the executables.
RUN chmod -R u=rwX,go=rX /output \
 && chmod 755 /output/usr/bin/hadolint /output/DEBIAN/postinst

RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/hadolint/changelog.Debian
RUN sed -i "s/hadolint_VERSION/$hadolint_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control

RUN dpkg-deb -Zxz --build /output /hadolint_${FULL_VERSION}.deb
