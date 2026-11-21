# Issabel dev stack. Use DOCKER="sudo docker" if your user is not in the docker group.
DOCKER  ?= docker
# sudo resets the caller's environment, so "PBX_IMAGE=... make up DOCKER='sudo docker'"
# would silently use the defaults: pass the compose variables explicitly through env.
COMPOSE_VARS := PBX_IMAGE ASTERISK_VERSION PHP_STREAM MARIADB_PKG SIPP_VERSION \
                PBX_HTTP_PORT PBX_HTTPS_PORT PBX_SIP_PORT PBX_PJSIP_PORT
COMPOSE_ENV  := $(foreach v,$(COMPOSE_VARS),$(if $($(v)),$(v)=$($(v))))
DOCKER_BIN   := $(lastword $(DOCKER))
COMPOSE      := $(filter-out $(DOCKER_BIN),$(DOCKER)) env $(COMPOSE_ENV) $(DOCKER_BIN) compose

.PHONY: build framework issabelpbx pbxmodule systemmodule myextension reportsmodule securitymodule agendamodule emailmodule endpointconfig smallmodules controlpanel up smoke shell cli logs down clean

build:            ## Build the layers in order (no buildx needed); sipp before issabelpbx, the layer most likely to fail
	$(COMPOSE) --profile build-only build base
	$(COMPOSE) --profile build-only build asterisk
	$(COMPOSE) --profile build-only build framework
	$(COMPOSE) --profile test build sipp
	$(COMPOSE) --profile build-only build issabelpbx

framework:        ## Rebuild only the framework layer (after editing ../framework or ../firstboot)
	$(COMPOSE) --profile build-only build framework

issabelpbx:       ## Rebuild only the issabelPBX layer (after editing ../issabelPBX; needs the framework image)
	$(COMPOSE) --profile build-only build issabelpbx

# The workspace .dockerignore only sends the earlier layers, so this layer gets
# its own context: a tar stream of ../pbx and pbxmodule/ (docker build -).
pbxmodule:        ## Build the pbx module layer (after editing ../pbx; needs the issabelpbx image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-pbx,pbx,;s,^tlania-distro/docker,docker,' -cf - tlania-pbx tlania-distro/docker/pbxmodule \
	  | $(DOCKER) build -t issabel/pbxmodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/issabelpbx:alma10 -f docker/pbxmodule/Dockerfile -

systemmodule:     ## Build the system module layer (after editing ../system; needs the pbxmodule image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-system,system,;s,^tlania-distro/docker,docker,' -cf - tlania-system tlania-distro/docker/systemmodule \
	  | $(DOCKER) build -t issabel/systemmodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/pbxmodule:alma10 $(if $(SPEC_SED),--build-arg SPEC_SED="$(SPEC_SED)") -f docker/systemmodule/Dockerfile -

myextension:      ## Build the my_extension layer (after editing ../my_extension; needs the systemmodule image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-my_extension,my_extension,;s,^tlania-distro/docker,docker,' -cf - tlania-my_extension tlania-distro/docker/myextension \
	  | $(DOCKER) build -t issabel/myextension:alma10 \
	      --build-arg BASE_IMAGE=issabel/systemmodule:alma10 -f docker/myextension/Dockerfile -

reportsmodule:    ## Build the reports layer (after editing ../reports; needs the myextension image)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-reports,reports,;s,^tlania-distro/docker,docker,' -cf - tlania-reports tlania-distro/docker/reportsmodule \
	  | $(DOCKER) build -t issabel/reportsmodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/myextension:alma10 -f docker/reportsmodule/Dockerfile -

securitymodule:   ## Build the security layer (after editing ../security; needs the myextension image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-security,security,;s,^tlania-portknock,portknock,;s,^tlania-distro/docker,docker,' -cf - tlania-security tlania-portknock tlania-distro/docker/securitymodule \
	  | $(DOCKER) build -t issabel/securitymodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/reportsmodule:alma10 -f docker/securitymodule/Dockerfile -

agendamodule:     ## Build the agenda layer (after editing ../agenda; needs the securitymodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-agenda,agenda,;s,^tlania-distro/docker,docker,' -cf - tlania-agenda tlania-distro/docker/agendamodule \
	  | $(DOCKER) build -t issabel/agendamodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/securitymodule:alma10 -f docker/agendamodule/Dockerfile -

emailmodule:      ## Build the email_admin + packetbl layer, upgrading issabel-system from ../system (after editing ../email_admin, ../packetbl or ../system; needs the agendamodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-email_admin,email_admin,;s,^tlania-packetbl,packetbl,;s,^tlania-system,system,;s,^tlania-distro/docker,docker,' -cf - tlania-email_admin tlania-packetbl tlania-system tlania-distro/docker/emailmodule \
	  | $(DOCKER) build -t issabel/emailmodule:alma10 \
	      --build-arg BASE_IMAGE=issabel/agendamodule:alma10 -f docker/emailmodule/Dockerfile -

endpointconfig:   ## Build the endpointconfig2 layer, upgrading issabel-agenda from ../agenda (after editing ../endpointconfig2 or ../agenda; needs the emailmodule image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-endpointconfig2,endpointconfig2,;s,^tlania-agenda,agenda,;s,^tlania-distro/docker,docker,' -cf - tlania-endpointconfig2 tlania-agenda tlania-distro/docker/endpointconfig \
	  | $(DOCKER) build -t issabel/endpointconfig:alma10 \
	      --build-arg BASE_IMAGE=issabel/emailmodule:alma10 -f docker/endpointconfig/Dockerfile -

smallmodules:     ## Build the geoip + prosody-auth + storage + extras layer (after editing ../geoip, ../prosody-auth, ../storage or ../extras; needs the endpointconfig image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-geoip,geoip,;s,^tlania-prosody-auth,prosody-auth,;s,^tlania-storage,storage,;s,^tlania-extras,extras,;s,^tlania-distro/docker,docker,' -cf - tlania-geoip tlania-prosody-auth tlania-storage tlania-extras tlania-distro/docker/smallmodules \
	  | $(DOCKER) build -t issabel/smallmodules:alma10 \
	      --build-arg BASE_IMAGE=issabel/endpointconfig:alma10 -f docker/smallmodules/Dockerfile -

controlpanel:     ## Build the Operator Panel layer, upgrading issabel-framework from ../framework (after editing ../panel-issabel5 or ../framework; needs the smallmodules image; run with -f compose.security.yaml)
	tar -C ../.. --exclude=.git --exclude=.github --transform 's,^tlania-control-panel,panel-issabel5,;s,^tlania-framework,framework,;s,^tlania-distro/docker,docker,' -cf - tlania-control-panel tlania-framework tlania-distro/docker/controlpanel \
	  | $(DOCKER) build -t issabel/controlpanel:alma10 \
	      --build-arg BASE_IMAGE=issabel/smallmodules:alma10 -f docker/controlpanel/Dockerfile -

up:               ## Start the pbx container (PBX_IMAGE=issabel/issabelpbx:alma10 or issabel/pbxmodule:alma10)
	$(COMPOSE) up -d pbx

smoke:            ## Run the smoke test against the running stack
	DOCKER="$(DOCKER)" ./tests/smoke.sh

shell:            ## Shell inside the pbx container
	$(COMPOSE) exec pbx bash

cli:              ## Asterisk CLI
	$(COMPOSE) exec pbx asterisk -rvvv

logs:             ## systemd journal of the pbx container
	$(COMPOSE) exec pbx journalctl -f

down:             ## Stop and remove containers
	$(COMPOSE) --profile test down

clean: down       ## Also remove the images
	$(DOCKER) image rm -f issabel/controlpanel:alma10 issabel/smallmodules:alma10 issabel/endpointconfig:alma10 issabel/emailmodule:alma10 issabel/agendamodule:alma10 issabel/securitymodule:alma10 issabel/reportsmodule:alma10 issabel/myextension:alma10 issabel/systemmodule:alma10 issabel/pbxmodule:alma10 issabel/issabelpbx:alma10 issabel/framework:alma10 issabel/pbx:alma10-ast24.0.0 issabel/base:alma10 issabel/sipp:v3.8.0
