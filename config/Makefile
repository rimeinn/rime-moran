DESTDIR ?= ../dist
RIME ?= $(or $(shell command -v rime),$(HOME)/.rime/bin/rime)
VARIANT ?= hant

components := $(addsuffix /recipe.toml,../common ../lib ../dicts ../emoji ../orthography prelude)
components += $(wildcard ../components/*/recipe.toml frontend/*/recipe.toml)

.PHONY: dist
dist:
	"$(RIME)" install --workspace ../build --source-dir "$(DESTDIR)" --staging-dir "$(DESTDIR)" \
	    . octagram-$(VARIANT)
	cp -a legacy/recipe.toml legacy/recipe.yaml legacy/recipes ../README*.md ../LICENSE ../AGENTS.md ../etc "$(DESTDIR)/"
	uv run python gen_catalog.py $(components) legacy/*.recipe.toml > "$(DESTDIR)/catalog.toml"
