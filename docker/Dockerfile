# Per-variant build args, set by the Makefile for each iRODS version:
#   BASE_IMAGE     e.g. ubuntu:18.04
#   IRODS_VERSION  e.g. 4.2.11
#   IRODS_PKG_REV  Debian revision of the iRODS packages ("-1~<codename>" for 4.2.11,
#                  "-0~<codename>" for 4.3.4)
ARG BASE_IMAGE
ARG IRODS_VERSION
ARG IRODS_PKG_REV

# Tool versions, the same for every image
ARG HTSLIB_VERSION=1.24
ARG SAMTOOLS_VERSION=1.24
ARG BCFTOOLS_VERSION=1.24
ARG DEFLATE_VERSION=1.25

FROM ${BASE_IMAGE} AS samtools_build

ARG IRODS_VERSION
ARG IRODS_PKG_REV
ARG HTSLIB_VERSION
ARG SAMTOOLS_VERSION
ARG BCFTOOLS_VERSION
ARG DEFLATE_VERSION

RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y && \
    apt-get install -qq -y --no-install-recommends \
      git \
      ca-certificates \
      autotools-dev \
      build-essential \
      autoconf \
      automake \
      libbz2-dev \
      libcurl4-openssl-dev \
      liblzma-dev \
      libssl-dev \
      libncurses-dev \
      zlib1g-dev \
      curl \
      dirmngr \
      gpg \
      gpg-agent \
      cmake \
      locales && \
      locale-gen en_GB en_GB.UTF-8 && \
      localedef -i en_GB -c -f UTF-8 -A /usr/share/locale/locale.alias en_GB.UTF-8

ENV LANG=en_GB.UTF-8 \
    LANGUAGE=en_GB \
    LC_ALL=en_GB.UTF-8

RUN . /etc/os-release && \
    mkdir -p /etc/apt/keyrings && \
    curl -sSL https://packages.irods.org/irods-signing-key.asc |\
    gpg --dearmor -o /etc/apt/keyrings/irods.gpg && \
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/irods.gpg] https://packages.irods.org/apt/ ${VERSION_CODENAME} main" \
      > /etc/apt/sources.list.d/renci-irods.list && \
    apt-get update && \
    apt-get install -q -y --no-install-recommends \
    irods-dev="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}" \
    irods-runtime="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}"

RUN cd /tmp && \
    curl -sSL -O https://github.com/ebiggers/libdeflate/releases/download/v${DEFLATE_VERSION}/libdeflate-${DEFLATE_VERSION}.tar.gz && \
    tar xzf libdeflate-${DEFLATE_VERSION}.tar.gz && \
    cd libdeflate-${DEFLATE_VERSION} && \
    cmake . && \
    make -j"$(nproc)" && \
    make install

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/htslib/releases/download/${HTSLIB_VERSION}/htslib-${HTSLIB_VERSION}.tar.bz2" && \
    tar xfj htslib-${HTSLIB_VERSION}.tar.bz2 && \
    cd htslib-${HTSLIB_VERSION} && \
    ./configure --enable-plugins --with-libdeflate && \
    make -j"$(nproc)" && \
    make install && \
    ldconfig

# The plugin's Makefile only builds hfile_irods for RTLD_GLOBAL loading on iRODS 4.2;
# patch it to do the same on 4.3, where hfile_irods otherwise segfaults (htslib-plugins issue 7).
COPY patches/htslib-plugins-201712-irods-4.3.patch /tmp/

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/htslib-plugins/archive/refs/tags/201712.tar.gz" && \
    tar xfz 201712.tar.gz && \
    cd htslib-plugins-201712 && \
    patch -p1 < /tmp/htslib-plugins-201712-irods-4.3.patch && \
    export IRODS_HOME=/usr/include/irods && \
    make && \
    make install

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/samtools/releases/download/${SAMTOOLS_VERSION}/samtools-${SAMTOOLS_VERSION}.tar.bz2" && \
    tar xfj samtools-${SAMTOOLS_VERSION}.tar.bz2 && \
    cd samtools-${SAMTOOLS_VERSION} && \
    ./configure --with-htslib=/tmp/htslib-${HTSLIB_VERSION} && \
    make -j"$(nproc)" && \
    make install

RUN cd /tmp && \
    curl -sSL -O "https://github.com/samtools/bcftools/releases/download/${BCFTOOLS_VERSION}/bcftools-${BCFTOOLS_VERSION}.tar.bz2" && \
    tar xfj bcftools-${BCFTOOLS_VERSION}.tar.bz2 && \
    cd bcftools-${BCFTOOLS_VERSION} && \
    ./configure --with-htslib=/tmp/htslib-${HTSLIB_VERSION} && \
    make -j"$(nproc)" && \
    make install

#
# Next stage: make everything smaller
#
FROM ${BASE_IMAGE}

ARG IRODS_VERSION
ARG IRODS_PKG_REV

# liburi-perl is required for plot-bamstats.
# libcurl4 was renamed libcurl4t64 in Ubuntu 24.04.
# gpg is only needed to add the iRODS apt repository; it is removed again afterwards.
RUN . /etc/os-release && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y && \
    DEBIAN_FRONTEND=noninteractive apt-get install -qq -y --no-install-recommends \
      ca-certificates \
      curl \
      $(apt-cache show libcurl4t64 >/dev/null 2>&1 && echo libcurl4t64 || echo libcurl4) \
      liburi-perl \
      gnuplot \
      gpg \
      perl \
      locales && \
    locale-gen en_GB en_GB.UTF-8 && \
    localedef -i en_GB -c -f UTF-8 -A /usr/share/locale/locale.alias en_GB.UTF-8 && \
    mkdir -p /etc/apt/keyrings && \
    curl -sSL https://packages.irods.org/irods-signing-key.asc |\
    gpg --dearmor -o /etc/apt/keyrings/irods.gpg && \
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/irods.gpg] https://packages.irods.org/apt/ ${VERSION_CODENAME} main" \
      > /etc/apt/sources.list.d/renci-irods.list && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      irods-runtime="${IRODS_VERSION}-${IRODS_PKG_REV}~${VERSION_CODENAME}" && \
    apt-mark auto gpg && \
    DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge -y && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

ENV LANG=en_GB.UTF-8 \
    LANGUAGE=en_GB \
    LC_ALL=en_GB.UTF-8

COPY --from=samtools_build /usr/local /usr/local

# Copy the singularity-wrapper scripts
ARG DOCKER_IMAGE
ARG DOCKER_TAG
ENV DOCKER_IMAGE="$DOCKER_IMAGE"
ENV DOCKER_TAG="$DOCKER_TAG"

RUN ldconfig

COPY --from=singularity ./scripts/* /usr/local/bin/
COPY ./manifest.txt /opt/wtsi-npg/etc/manifest.txt

# Create and switch to New user
ARG USER=appuser
ARG UID=1000
ARG GID=$UID

# Ubuntu 24.04 images ship an "ubuntu" user with UID/GID 1000; remove it so ours can take that ID
RUN if id ubuntu >/dev/null 2>&1; then userdel --remove ubuntu; fi && \
    groupadd --gid $GID $USER && \
    useradd --uid $UID --gid $GID --shell /bin/bash --create-home $USER

USER $USER

CMD ["/bin/bash"]

