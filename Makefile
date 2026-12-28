# The pilot's documentation is checked by the framework documentation's
# checker (reasonr-docs, at DOCS): the links, the pages nothing links to,
# and every excerpt of the model (from=pilot-model:…) against pilot-model at
# MODEL, which make deps checks out into .deps/pilot-model.
MODEL ?= v0.8.2
DOCS ?= ../reasonr-docs

.PHONY: check deps instructions

check:
	go run -C $(DOCS) ./cmd/doccheck -reasonrd none -from pilot-model=$(CURDIR)/.deps/pilot-model $(CURDIR)

deps:
	rm -rf .deps/pilot-model
	git -c advice.detachedHead=false clone -q --depth 1 --branch $(MODEL) https://github.com/reasonr-lang/pilot-model .deps/pilot-model

# The instructions of the pilot's lessons (plan 0045 of reasonr-compiler,
# T3), in the languages of the apps' texts: each lesson's page with its
# steps' screenshots and a video with subtitles and a voice-over by Piper.
# They need the pilot's reasonrd (make -C .deps/pilot-model tools), the
# pilot's UI build (UI, pilot-ui/web/dist), ffmpeg, Piper (PIPER) and its
# voices (VOICES: en_US-amy-medium.onnx, de_DE-thorsten-medium.onnx).
UI ?= $(CURDIR)/../pilot-ui/web/dist
VOICES ?= $(HOME)/.local/piper
REASONRD ?= reasonrd
REASONR ?= reasonr

# The model's modules (pilot-geo, reasonr-auth) first: a fresh clone has
# none, and the tests do not download them.
instructions:
	rm -rf instructions
	cd .deps/pilot-model && $(REASONR) mod download
	cd .deps/pilot-model && $(REASONRD) test --driver web --ui $(UI) --run '.' --record $(CURDIR)/instructions \
	  --record-voice $(VOICES)/voices-en_US-amy-medium.onnx src > /dev/null
	cd .deps/pilot-model && $(REASONRD) test --driver web --ui $(UI) --run '.' --record $(CURDIR)/instructions --record-lang de \
	  --record-voice $(VOICES)/voices-de_DE-thorsten-medium.onnx src > /dev/null

# The stages of continuous delivery (reasonr-release): commit — the fast
# checks, no service, run before every commit by .githooks/pre-commit
# (git config core.hooksPath .githooks) and first in a release, every
# repository at once; acceptance — the slower checks, against the
# services (REASONR_TEST_*), after it.
.PHONY: commit acceptance
commit: check
acceptance:
