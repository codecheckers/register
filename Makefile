default: render

# Local API keys, see .env.example. Optional, the file is git-ignored and every
# variable can also be passed per invocation, e.g. make render OPENALEX_API_KEY=abc
-include .env

ifdef OPENALEX_API_KEY
export OPENALEX_API_KEY
endif

ifdef ZENODO_TOKEN
export ZENODO_TOKEN
endif

ifdef WIKIBASE_USER
export WIKIBASE_USER
endif

ifdef WIKIBASE_TOKEN
export WIKIBASE_TOKEN
endif

ifdef OSF_PAT
export OSF_PAT
endif

version:
	R -q -e "library('codecheck'); sessionInfo();"

# show which API keys the render targets will use, without printing them
env:
	@echo "OPENALEX_API_KEY: $(if $(OPENALEX_API_KEY),set ($(shell echo -n '$(OPENALEX_API_KEY)' | wc -c) characters),not set, using the anonymous OpenAlex quota)"
	@echo "GITHUB_PAT:       $(if $(shell grep -s GITHUB_PAT ~/.Renviron),set in ~/.Renviron,not found in ~/.Renviron)"
	@echo "ZENODO_TOKEN:     $(if $(ZENODO_TOKEN),set ($(shell echo -n '$(ZENODO_TOKEN)' | wc -c) characters),not set, needed only for the zenodo_* targets)"
	@echo "WIKIBASE_USER:    $(if $(WIKIBASE_USER),set,not set, needed only for pushing to codecheck.wikibase.cloud)"
	@echo "WIKIBASE_TOKEN:   $(if $(WIKIBASE_TOKEN),set ($(shell echo -n '$(WIKIBASE_TOKEN)' | wc -c) characters),not set, needed only for pushing to codecheck.wikibase.cloud)"
	@echo "OSF_PAT:          $(if $(OSF_PAT),set ($(shell echo -n '$(OSF_PAT)' | wc -c) characters),not set, using the anonymous OSF quota)"

# same installation path as the Dockerfile, so the local environment matches
# the codecheckers/register image
install:
	R -q -e "pak::pak('codecheckers/codecheck');"

install_local:
	R -q -e "devtools::install('../codecheck', upgrade = FALSE);"

# CHECK_ZENODO=0 skips the Zenodo curation policy audit, which costs one
# (cached) API request per certificate on a cold render
# PRUNE_STALE=1 actually removes a certificate's OpenAlex ID/abstract when this
# render's live lookup conclusively confirms it is no longer available -
# routine renders never do this, a lookup that merely failed always keeps the
# previous value regardless of this flag, see resolve_external_field()
render: version env pandoc_warn
	R -q -e "codecheck::register_render(parallel = TRUE, check_zenodo_policy = $(if $(filter 0,$(CHECK_ZENODO)),FALSE,TRUE), prune_unavailable_metadata = $(if $(filter 1,$(PRUNE_STALE)),TRUE,FALSE));"
	./test/stray_files.sh

stats: version
	R -q -e "codecheck::register_update_stats();"

cert:
ifndef CERT_ID
	$(error Usage: make cert CERT_ID=2024-017)
endif
	R -q -e "codecheck::register_render_cert('$(CERT_ID)');"

clean: version
	R -q -e "codecheck::register_clear_cache();"

# refresh what is cached about some certificates only - their codecheck.yml,
# abstract, OpenAlex ID, PDF link and policy records - and keep the rest of the
# cache, e.g. after a codecheck.yml was corrected at its source:
# make clean_cert CERT_ID="2025-009 2025-010"
clean_cert:
ifndef CERT_ID
	$(error Usage: make clean_cert CERT_ID=2025-009 or CERT_ID="2025-009 2025-010")
endif
	R -q -e "codecheck::register_clear_cache(strsplit('$(CERT_ID)', '[ ,]+')[[1]]);"

check: clean
	R -q -e "codecheck::register_check(); warnings();"

check_latest: clean
	R -q -e "register = read.csv('register.csv', as.is = TRUE, comment.char = '#'); codecheck::register_check(from = nrow(register), to = nrow(register) - 5);"

# audit a published certificate record against the CODECHECK Zenodo community
# curation policy, https://zenodo.org/communities/codecheck/curation-policy
# Read-only, no token needed.
zenodo_check:
ifndef CERT_ID
	$(error Usage: make zenodo_check CERT_ID=2026-023)
endif
	R -q -e "codecheck::check_zenodo_record('$(CERT_ID)');"

# propose the metadata corrections for a published certificate record. Dry run
# by default, pass APPLY=1 to write the changes to Zenodo, which needs a
# ZENODO_TOKEN with write access (see .env.example).
zenodo_curate:
ifndef CERT_ID
	$(error Usage: make zenodo_curate CERT_ID=2026-023 [APPLY=1])
endif
	R -q -e "codecheck::curate_zenodo_record('$(CERT_ID)', dry_run = $(if $(APPLY),FALSE,TRUE));"
# curate Zenodo records of the register: only the mechanical corrections,
# whose target value follows from the certificate ID or codecheck.yml. Dry run
# by default, pass APPLY=1 to write. Excludes creator names, which need review.
# CERTS=2020-001,2024-023 restricts the run to those certificates.
zenodo_curate_all:
	R -q -e "\
	  reg <- read.csv('register.csv', as.is = TRUE, comment.char = '#'); \
	  full <- jsonlite::fromJSON('docs/register.json'); \
	  tbl <- merge(data.frame(Certificate = full[['Certificate ID']], Report = full[['Report']], stringsAsFactors = FALSE), \
	               data.frame(Certificate = reg[['Certificate']], Repository = reg[['Repository']], stringsAsFactors = FALSE), by = 'Certificate'); \
	  certs <- trimws(strsplit('$(CERTS)', ',')[[1]]); \
	  if (any(nchar(certs) > 0)) tbl <- tbl[tbl[['Certificate']] %in% certs, ]; \
	  res <- codecheck::curate_register_zenodo_records(tbl, dry_run = $(if $(APPLY),FALSE,TRUE)); \
	  write.csv(res, 'zenodo_curation_result.csv', row.names = FALSE);"
.phony: zenodo_check, zenodo_curate, zenodo_curate_all

# rewrite the generated pages on codecheck.wikibase.cloud (Main Page,
# certificate index, Wikidata export, ...) from the rendered register and the
# instance, see codecheck::publish_wikibase_pages(). Reads docs/register.json,
# so render first. Dry run by default, pass APPLY=1 to write, which needs
# WIKIBASE_USER and WIKIBASE_TOKEN (see .env.example). WIKIBASE_LOG is the edit
# log whose submitted QuickStatements batches the Wikidata export page lists.
WIKIBASE_LOG ?= ../codecheck/wikidata/wikibase-log.csv
wikibase: version env
	R -q -e "codecheck::publish_wikibase_pages('.', dry_run = $(if $(APPLY),FALSE,TRUE), log_file = $(if $(wildcard $(WIKIBASE_LOG)),'$(WIKIBASE_LOG)',NULL));"
.phony: wikibase

# write the QuickStatements batches for the Wikidata import, see
# codecheck::preview_wikidata_export(). Runs in the codecheck R package folder
# (CODECHECK_DIR), so the batches land in its wikidata/ folder next to the edit
# log. Nothing is sent to Wikidata: the batches are pasted into QuickStatements
# by hand. Reads register.csv and docs/register.json, so render first. Pass
# PUBLISH=1 to also write the preview to the Wikibase as Project:Wikidata export
# (needs WIKIBASE_USER and WIKIBASE_TOKEN). The edit log makes the preview refuse
# a batch while an earlier one, recorded as submitted, still has unresolved
# entities; pass FORCE=1 once you know those are new, not a failed batch.
CODECHECK_DIR ?= ../codecheck
wikidata: version env
	cd $(CODECHECK_DIR) && R -q -e "invisible(codecheck::preview_wikidata_export('$(CURDIR)', out_dir = 'wikidata', log_file = 'wikidata/wikibase-log.csv', publish = $(if $(PUBLISH),TRUE,FALSE), force = $(if $(FORCE),TRUE,FALSE)));"
	@echo ""
	@echo "Batches are in $(CODECHECK_DIR)/wikidata/ - nothing was sent to Wikidata. Manual steps:"
	@echo "  1. paste wikidata-works.qs into https://quickstatements.toolforge.org/ and run it"
	@echo "  2. record it: quickstatements_submitted('wikidata-works', url = '<editgroups URL>')"
	@echo "  3. run 'make wikidata' again: the works now resolve, the certificates batch is complete"
	@echo "  4. paste wikidata-certificates.qs, record it with quickstatements_submitted('wikidata-certificates', url = ...)"
	@echo "  5. verify_wikidata_export(), then enter the new Q numbers in the Wikidata column of register.csv"
	@echo "Full procedure: vignette('codecheck_wikidata', package = 'codecheck') or"
	@echo "  $(CODECHECK_DIR)/vignettes/codecheck_wikidata.Rmd"
.phony: wikidata

# write the QuickStatements batch that adds to items already on Wikidata every
# statement of the model they do not carry yet, see
# codecheck::preview_wikidata_updates(). Same folder and edit log as 'make
# wikidata', and nothing is sent either. Next to the batch it writes
# wikidata-updates.csv, which marks each item as created by the CODECHECK export
# or by someone else, and lists the statements whose value differs from the
# item's - those are not in the batch. ORIGIN=0 skips the per-item lookup of who
# created it, which costs one request per item.
wikidata_updates: version env
	cd $(CODECHECK_DIR) && R -q -e "invisible(codecheck::preview_wikidata_updates('$(CURDIR)', out_dir = 'wikidata', log_file = 'wikidata/wikibase-log.csv', origin = $(if $(filter 0,$(ORIGIN)),FALSE,TRUE)));"
	@echo ""
	@echo "The batch is in $(CODECHECK_DIR)/wikidata/ - nothing was sent to Wikidata. Manual steps:"
	@echo "  1. review wikidata-updates.csv, above all the additions to items of origin 'other' or 'quickstatements'"
	@echo "  2. paste wikidata-updates.qs into https://quickstatements.toolforge.org/ and run it"
	@echo "  3. record it: quickstatements_submitted('wikidata-updates', url = '<editgroups URL>')"
	@echo "  4. the 'differs' rows of the report are for a person to settle on Wikidata itself"
	@echo "  5. if wikidata-ranks.qs was written: paste it into QuickStatements 3.0, https://qs-dev.toolforge.org/"
	@echo "     (classic QuickStatements cannot set ranks), or deprecate the listed IDs by hand;"
	@echo "     record it: quickstatements_submitted('wikidata-ranks', url = '<batch URL>')"
.phony: wikidata_updates

# automated build is active via GitHub Action
image_build:
	docker build --tag codecheckers/register:latest --no-cache .

image_push: image_build
	docker push codecheckers/register:latest
.phony: image_build, image_push

image_render: $(eval SHELL:=/bin/bash)
	docker pull codecheckers/register:latest
	source ~/.Renviron && docker run --rm -it --user rstudio -v $(shell pwd):/register:rw -e GITHUB_PAT=$$GITHUB_PAT codecheckers/register:latest

# serve the docs/ directory locally using nginx on port 80. Mounts
# nginx.conf so a missing path serves docs/404.html, same as GitHub Pages -
# without it, the branded 404 page (generate_404_page()) could only ever be
# checked after deploying.
# SERVE_NETWORK=host runs nginx on the host's network instead of Docker's
# bridge (Linux only): a VPN that routes the bridge subnet into its tunnel makes
# the page unreachable with the default, see serve-vpn-check.
SERVE_NETWORK ?= bridge
serve: $(if $(filter host,$(SERVE_NETWORK)),,serve-vpn-check)
	docker run --rm -d --name codecheck-register-nginx $(if $(filter host,$(SERVE_NETWORK)),--network host,-p 80:80) \
		-v $(shell pwd)/docs:/usr/share/nginx/html:ro \
		-v $(shell pwd)/nginx.conf:/etc/nginx/conf.d/default.conf:ro \
		nginx:alpine
	@echo "Serving docs/ at http://localhost"
	@echo "Run 'make serve-stop' to stop the server"

# headless-Chrome screenshots of the rendered docs/ at phone/tablet/desktop
# widths, see test/screenshot.sh for options (paths, viewports, output dir)
screenshots:
	./test/screenshot.sh $(PATHS)

# report pages that scroll sideways at phone width, i.e. content cut off with
# no way to reach it; PATHS and WIDTH override the defaults
overflow:
	./test/overflow.py $(if $(WIDTH),--width $(WIDTH)) $(PATHS)

# report temporary render files and page-local libs/ folders left in docs/,
# also run at the end of every render
stray_check:
	./test/stray_files.sh

# compare the local pandoc with the one in the CI image that renders docs/;
# a differing major or minor version rewrites docs/ with whitespace-only
# changes and exits non-zero, see the README section "Pandoc version"
# IMAGE and PANDOC_CI_VERSION override the image and the fallback version
pandoc_check:
	./test/pandoc_check.sh $(if $(IMAGE),-i $(IMAGE)) $(if $(PANDOC_CI_VERSION),-e $(PANDOC_CI_VERSION))

# the same check as a warning, as a prerequisite of render: a mismatch is
# worth knowing about before the diff lands in docs/, but it must never stop
# a render that was asked for
pandoc_warn:
	@./test/pandoc_check.sh $(if $(IMAGE),-i $(IMAGE)) $(if $(PANDOC_CI_VERSION),-e $(PANDOC_CI_VERSION)) || true
.phony: screenshots, overflow, stray_check, pandoc_check, pandoc_warn

# warn when the route to the Docker bridge's containers does not use the bridge
# device, which is what a VPN client does when it captures the subnet
serve-vpn-check:
	@ip route get $$(docker network inspect bridge -f '{{(index .IPAM.Config 0).Subnet}}' | sed 's|0/[0-9]*$$|2|') 2>/dev/null | grep -q 'dev docker0' || echo "WARNING: the Docker bridge subnet is not routed via docker0, probably a VPN; http://localhost will not answer. Use: make serve SERVE_NETWORK=host"

# stop the local nginx server
serve-stop:
	docker stop codecheck-register-nginx
	@echo "Stopped nginx server"
.phony: serve, serve-stop, serve-vpn-check
