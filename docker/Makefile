TAG=$(shell git describe --always)
ifeq ($(GITHUB_ACTIONS),true)
DOCKER_REGISTRY?=ghcr.io
DOCKER_USER?=$(GITHUB_REPOSITORY_OWNER)
else
DOCKER_REGISTRY?=docker.io
DOCKER_USER?=wsinpg
endif

#DOCKER_REGISTRY=ghcr.io
#DOCKER_USER=wtsi-npg

NOW=$(shell date --utc --iso-8601=seconds)

DOCKER_PREFIX?=$(DOCKER_REGISTRY)/$(DOCKER_USER)
DOCKER_ARGS ?= --progress=plain --rm

.PHONY: all clean push remote-clean

image_names := samtools

git_url=$(shell git remote get-url origin)
git_commit=$(shell git log --pretty=format:'%H' -n 1)

# One image per iRODS client version. Each is tagged $(TAG)-irods-<version>.
# A client only works with a server of the same iRODS version.
IRODS_VERSIONS := 4.2.11 4.3.4
# The variant that is also tagged "latest"
LATEST_IRODS_VERSION := 4.2.11

# Base image and iRODS package revision (the "-N~<codename>" suffix) per iRODS version
BASE_IMAGE_4.2.11 := ubuntu:18.04
IRODS_PKG_REV_4.2.11 := 1
BASE_IMAGE_4.3.4 := ubuntu:24.04
IRODS_PKG_REV_4.3.4 := 0

images := $(foreach v,$(IRODS_VERSIONS),samtools.$(TAG)-irods-$(v))
remote := $(addsuffix .pushed, $(images))

all: $(images)

push: $(remote)

$(images): samtools.$(TAG)-irods-%: Dockerfile patches/htslib-plugins-201712-irods-4.3.patch
	docker buildx build $(DOCKER_ARGS) \
	--load \
	--build-context singularity=../singularity \
	--build-arg BASE_IMAGE=$(BASE_IMAGE_$*) \
	--build-arg DOCKER_IMAGE=samtools \
	--build-arg DOCKER_TAG=$(TAG)-irods-$* \
	--build-arg IRODS_VERSION=$* \
	--build-arg IRODS_PKG_REV=$(IRODS_PKG_REV_$*) \
	--build-arg BATON_VERSION=6.1.0 \
	--build-arg HTSLIB_VERSION=1.24 \
	--build-arg SAMTOOLS_VERSION=1.24 \
	--build-arg BCFTOOLS_VERSION=1.24 \
	--build-arg DEFLATE_VERSION=1.25 \
	--label org.opencontainers.image.title=$(image_names) \
	--label org.opencontainers.image.source=$(git_url) \
	--label org.opencontainers.image.revision=$(git_commit) \
	--label org.opencontainers.image.version=$(TAG)-irods-$* \
	--label org.opencontainers.image.created=$(NOW) \
	--label org.opencontainers.image.vendor=npg.sanger.ac.uk \
	$(if $(filter $*,$(LATEST_IRODS_VERSION)),--tag $(DOCKER_PREFIX)/samtools:latest) \
	--tag $(DOCKER_PREFIX)/samtools:$(TAG)-irods-$* --file $< .
	touch $@

$(remote): samtools.$(TAG)-irods-%.pushed: samtools.$(TAG)-irods-%
	docker push $(DOCKER_PREFIX)/samtools:$(TAG)-irods-$*
	$(if $(filter $*,$(LATEST_IRODS_VERSION)),docker push $(DOCKER_PREFIX)/samtools:latest)
	touch $@

remote-clean:
	rm -f $(remote)

clean:
	rm -f $(foreach image_name,$(image_names), $(image_name)*)
