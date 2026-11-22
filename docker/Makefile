# Tlania dev stack. Use DOCKER="sudo docker" if your user is not in the docker group.
DOCKER  ?= docker
# sudo resets the caller's environment, so "PBX_IMAGE=... make up DOCKER='sudo docker'"
# would silently use the defaults: pass the compose variables explicitly through env.
COMPOSE_VARS := PBX_IMAGE ASTERISK_VERSION PHP_STREAM MARIADB_PKG SIPP_VERSION PBX_SUBNET PBX_IP SIPPTEST_IP \
                PBX_HTTP_PORT PBX_HTTPS_PORT PBX_SIP_PORT PBX_PJSIP_PORT
COMPOSE_ENV  := $(foreach v,$(COMPOSE_VARS),$(if $($(v)),$(v)=$($(v))))
DOCKER_BIN   := $(lastword $(DOCKER))
# COMPOSE_FILES="-f compose.yaml -f compose.security.yaml" for the deb13 image (nftables needs NET_ADMIN)
COMPOSE_FILES ?=
COMPOSE      := $(filter-out $(DOCKER_BIN),$(DOCKER)) env $(COMPOSE_ENV) $(DOCKER_BIN) compose $(COMPOSE_FILES)

.PHONY: debs deb build framework tlaniapbx pbxmodule systemmodule myextension reportsmodule securitymodule agendamodule emailmodule endpointconfig smallmodules controlpanel up smoke shell cli logs down clean

debs:             ## Build the Debian 13 .deb set into deb/repo (deb/build-debs.sh: ASTERISK_DEBS=<dir>, or DEBS_FROM=<dir> for a prebuilt set)
	DOCKER="$(DOCKER)" ./deb/build-debs.sh

deb:              ## Build tlania/pbx:deb13: ONE apt-get install of deb/repo on tlania/base:deb13-clean (run with PBX_IMAGE=tlania/pbx:deb13 and -f compose.security.yaml: the first boot loads nftables)
	$(DOCKER) build -t tlania/pbx:deb13 --build-arg BASE_IMAGE=tlania/base:deb13-clean -f deb/Dockerfile .

build:            ## Build the layers in order (no buildx needed); sipp before tlaniapbx, the layer most likely to fail
	$(COMPOSE) --profile build-only build base
	$(COMPOSE) --profile build-only build asterisk
	$(COMPOSE) --profile build-only build framework
	$(COMPOSE) --profile test build sipp
	$(COMPOSE) --profile build-only build tlaniapbx

framework:        ## Rebuild only the framework layer (after editing ../../tlania-framework or ../../tlania-firstboot)
	$(COMPOSE) --profile build-only build framework

tlaniapbx:       ## Rebuild only the tlaniaPBX layer (after editing ../../tlaniaPBX; needs the framework image)
	$(COMPOSE) --profile build-only build tlaniapbx

# The workspace .dockerignore only sends the earlier layers, so this layer gets
# its own context: a tar stream of ../../tlania-pbx and pbxmodule/ (docker build -).
pbxmodule:        ## Build the pbx module layer (after editing ../../tlania-pbx; needs the tlaniapbx image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-pbx,pbx,;s,^tlania-distro/docker,docker,' -cf - tlania-pbx tlania-distro/docker/pbxmodule \
	  | $(DOCKER) build -t tlania/pbxmodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/tlaniapbx:alma10 -f docker/pbxmodule/Dockerfile -

systemmodule:     ## Build the system module layer (after editing ../../tlania-system; needs the pbxmodule image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-system,system,;s,^tlania-distro/docker,docker,' -cf - tlania-system tlania-distro/docker/systemmodule \
	  | $(DOCKER) build -t tlania/systemmodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/pbxmodule:alma10 $(if $(SPEC_SED),--build-arg SPEC_SED="$(SPEC_SED)") -f docker/systemmodule/Dockerfile -

myextension:      ## Build the my_extension layer (after editing ../../tlania-my_extension; needs the systemmodule image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-my_extension,my_extension,;s,^tlania-distro/docker,docker,' -cf - tlania-my_extension tlania-distro/docker/myextension \
	  | $(DOCKER) build -t tlania/myextension:alma10 \
	      --build-arg BASE_IMAGE=tlania/systemmodule:alma10 -f docker/myextension/Dockerfile -

reportsmodule:    ## Build the reports layer (after editing ../../tlania-reports; needs the myextension image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-reports,reports,;s,^tlania-distro/docker,docker,' -cf - tlania-reports tlania-distro/docker/reportsmodule \
	  | $(DOCKER) build -t tlania/reportsmodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/myextension:alma10 -f docker/reportsmodule/Dockerfile -

securitymodule:   ## Build the security layer (after editing ../../tlania-security; needs the myextension image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-security,security,;s,^tlania-portknock,portknock,;s,^tlania-distro/docker,docker,' -cf - tlania-security tlania-portknock tlania-distro/docker/securitymodule \
	  | $(DOCKER) build -t tlania/securitymodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/reportsmodule:alma10 -f docker/securitymodule/Dockerfile -

agendamodule:     ## Build the agenda layer (after editing ../../tlania-agenda; needs the securitymodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-agenda,agenda,;s,^tlania-distro/docker,docker,' -cf - tlania-agenda tlania-distro/docker/agendamodule \
	  | $(DOCKER) build -t tlania/agendamodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/securitymodule:alma10 -f docker/agendamodule/Dockerfile -

emailmodule:      ## Build the email_admin + packetbl layer, upgrading tlania-system from ../../tlania-system (after editing ../../tlania-email_admin, ../../tlania-packetbl or ../../tlania-system; needs the agendamodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-email_admin,email_admin,;s,^tlania-packetbl,packetbl,;s,^tlania-system,system,;s,^tlania-distro/docker,docker,' -cf - tlania-email_admin tlania-packetbl tlania-system tlania-distro/docker/emailmodule \
	  | $(DOCKER) build -t tlania/emailmodule:alma10 \
	      --build-arg BASE_IMAGE=tlania/agendamodule:alma10 -f docker/emailmodule/Dockerfile -

endpointconfig:   ## Build the endpointconfig2 layer, upgrading tlania-agenda from ../../tlania-agenda (after editing ../../tlania-endpointconfig2 or ../../tlania-agenda; needs the emailmodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-endpointconfig2,endpointconfig2,;s,^tlania-agenda,agenda,;s,^tlania-distro/docker,docker,' -cf - tlania-endpointconfig2 tlania-agenda tlania-distro/docker/endpointconfig \
	  | $(DOCKER) build -t tlania/endpointconfig:alma10 \
	      --build-arg BASE_IMAGE=tlania/emailmodule:alma10 -f docker/endpointconfig/Dockerfile -

smallmodules:     ## Build the geoip + prosody-auth + storage + extras layer (after editing ../../tlania-geoip, ../../tlania-prosody-auth, ../../tlania-storage or ../../tlania-extras; needs the endpointconfig image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-geoip,geoip,;s,^tlania-prosody-auth,prosody-auth,;s,^tlania-storage,storage,;s,^tlania-extras,extras,;s,^tlania-distro/docker,docker,' -cf - tlania-geoip tlania-prosody-auth tlania-storage tlania-extras tlania-distro/docker/smallmodules \
	  | $(DOCKER) build -t tlania/smallmodules:alma10 \
	      --build-arg BASE_IMAGE=tlania/endpointconfig:alma10 -f docker/smallmodules/Dockerfile -

controlpanel:     ## Build the Operator Panel layer, upgrading tlania-framework from ../../tlania-framework (after editing ../../tlania-control-panel or ../../tlania-framework; needs the smallmodules image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-control-panel,control-panel,;s,^tlania-framework,framework,;s,^tlania-distro/docker,docker,' -cf - tlania-control-panel tlania-framework tlania-distro/docker/controlpanel \
	  | $(DOCKER) build -t tlania/controlpanel:alma10 \
	      --build-arg BASE_IMAGE=tlania/smallmodules:alma10 -f docker/controlpanel/Dockerfile -

up:               ## Start the pbx container (PBX_IMAGE=tlania/tlaniapbx:alma10 or tlania/pbxmodule:alma10)
	$(COMPOSE) up -d pbx

# smoke.sh runs "$DOCKER compose": hand it the compose variables too (sudo drops them).
smoke:            ## Run the smoke test against the running stack
	DOCKER="$(filter-out $(DOCKER_BIN),$(DOCKER)) env $(COMPOSE_ENV) $(DOCKER_BIN)" ./tests/smoke.sh

shell:            ## Shell inside the pbx container
	$(COMPOSE) exec pbx bash

cli:              ## Asterisk CLI
	$(COMPOSE) exec pbx asterisk -rvvv

logs:             ## systemd journal of the pbx container
	$(COMPOSE) exec pbx journalctl -f

down:             ## Stop and remove containers
	$(COMPOSE) --profile test down

clean: down       ## Also remove the images
	$(DOCKER) image rm -f tlania/controlpanel:alma10 tlania/smallmodules:alma10 tlania/endpointconfig:alma10 tlania/emailmodule:alma10 tlania/agendamodule:alma10 tlania/securitymodule:alma10 tlania/reportsmodule:alma10 tlania/myextension:alma10 tlania/systemmodule:alma10 tlania/pbxmodule:alma10 tlania/tlaniapbx:alma10 tlania/framework:alma10 tlania/pbx:alma10-ast24.0.0 tlania/base:alma10 tlania/sipp:v3.8.0
