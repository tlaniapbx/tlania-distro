# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# Tlania dev stack. Use DOCKER="sudo docker" if your user is not in the docker group.
DOCKER  ?= docker
# sudo resets the caller's environment, so "PBX_IMAGE=... make up DOCKER='sudo docker'"
# would silently use the defaults: pass the compose variables explicitly through env.
COMPOSE_VARS := PBX_IMAGE ASTERISK_VERSION SIPP_VERSION PBX_SUBNET PBX_IP SIPPTEST_IP \
                PBX_HTTP_PORT PBX_HTTPS_PORT PBX_SIP_PORT PBX_PJSIP_PORT
COMPOSE_ENV  := $(foreach v,$(COMPOSE_VARS),$(if $($(v)),$(v)=$($(v))))
DOCKER_BIN   := $(lastword $(DOCKER))
# The first boot of tlania/pbx:deb13 loads the Tlania firewall: nftables needs NET_ADMIN.
COMPOSE_FILES ?= -f compose.yaml -f compose.security.yaml
COMPOSE      := $(filter-out $(DOCKER_BIN),$(DOCKER)) env $(COMPOSE_ENV) $(DOCKER_BIN) compose $(COMPOSE_FILES)

.PHONY: debs deb check-image sipp build up smoke shell cli logs down clean lifecycle

debs:             ## Build the Debian 13 .deb set into deb/repo (deb/build-debs.sh: ASTERISK_DEBS=<dir> SOUNDS_DEBS=<dir>, or DEBS_FROM=<dir> for a prebuilt set)
	DOCKER="$(DOCKER)" ./deb/build-debs.sh

deb:              ## Build tlania/pbx:deb13: ONE apt-get install of deb/repo on tlania/base:deb13-clean
	$(DOCKER) build -t tlania/pbx:deb13 --build-arg BASE_IMAGE=tlania/base:deb13-clean -f deb/Dockerfile .

# Also part of smoke; this runs it against a built image without starting the stack.
check-image:      ## The image (IMAGE, tlania/pbx:deb13) has the sibling HEAD package versions and the docker drop-ins
	IN_IMAGE="$(DOCKER) run --rm -i --entrypoint= $(or $(IMAGE),tlania/pbx:deb13)" ./tests/image_current_check.sh

sipp:             ## Build the SIPp test image (tlania/sipp)
	$(COMPOSE) --profile test build sipp

build: sipp deb   ## Build the test images (needs deb/repo from "make debs")

up:               ## Start the pbx container (PBX_IMAGE, tlania/pbx:deb13 by default)
	$(COMPOSE) up -d pbx

# smoke.sh runs "$DOCKER compose": hand it the compose variables too (sudo drops them).
smoke:            ## Run the smoke test against the running stack
	DOCKER="$(filter-out $(DOCKER_BIN),$(DOCKER)) env $(COMPOSE_ENV) $(DOCKER_BIN)" ./tests/smoke.sh

# Relative REPO, DEB_DIR and UPGRADE_FROM paths are relative to this directory (make -C docker).
lifecycle:        ## tests/deb_lifecycle_test.sh of REPO=<repo path> in a systemd container (DEB_DIR=<dir>, UPGRADE_FROM=<old .deb>)
	@test -n "$(REPO)" || { echo "usage: make lifecycle REPO=<repo path> [DEB_DIR=<dir>] [UPGRADE_FROM=<old .deb>]" >&2; exit 2; }
	DOCKER="$(DOCKER)" ./lifecycle/run-lifecycle.sh "$(REPO)" $(if $(DEB_DIR),--deb-dir "$(DEB_DIR)") $(if $(UPGRADE_FROM),--upgrade-from "$(UPGRADE_FROM)")

shell:            ## Shell inside the pbx container
	$(COMPOSE) exec pbx bash

cli:              ## Asterisk CLI
	$(COMPOSE) exec pbx asterisk -rvvv

logs:             ## systemd journal of the pbx container
	$(COMPOSE) exec pbx journalctl -f

down:             ## Stop and remove containers
	$(COMPOSE) --profile test down

clean: down       ## Also remove the images
	$(DOCKER) image rm -f tlania/pbx:deb13 tlania/sipp:$(or $(SIPP_VERSION),v3.8.0)
