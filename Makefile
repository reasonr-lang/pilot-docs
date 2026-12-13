# The pilot's documentation is checked by the framework documentation's
# checker (reasonr-docs, at DOCS): the links, the pages nothing links to,
# and every excerpt of the model (from=pilot-model:…) against pilot-model at
# MODEL, which make deps checks out into .deps/pilot-model.
MODEL ?= v0.7.5
DOCS ?= ../reasonr-docs

.PHONY: check deps

check:
	go run -C $(DOCS) ./cmd/doccheck -reasonrd none -from pilot-model=$(CURDIR)/.deps/pilot-model $(CURDIR)

deps:
	rm -rf .deps/pilot-model
	git -c advice.detachedHead=false clone -q --depth 1 --branch $(MODEL) https://github.com/tycheg/pilot-model .deps/pilot-model
