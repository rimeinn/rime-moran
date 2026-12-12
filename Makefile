DESTDIR ?= $(CURDIR)/dist

quick: chars zrmdb zrlf opencc
all: quick dict
dict: update-compact-dicts

chars zrmdb chaifen mdict:
	$(MAKE) -C components/chars $@

zrlf:
	$(MAKE) -C components/zrlf

opencc: chaifen
	$(MAKE) -C components/chars opencc
	$(MAKE) -C emoji/opencc
	$(MAKE) -C orthography/opencc

update-compact-dicts: zrmdb
update-compact-dicts sync-essay:
	$(MAKE) -C dicts $@

dazhu: chars zrlf opencc
	$(MAKE) -C components/fixed dazhu

dist: quick
	$(MAKE) -C config dist DESTDIR="$(abspath $(DESTDIR))"

clean:
	$(MAKE) -C components/chars clean
	$(MAKE) -C components/zrlf clean
	$(MAKE) -C components/fixed clean
	$(MAKE) -C emoji/opencc clean
	$(MAKE) -C orthography/opencc clean
	rm -rf dist

lint-python:
	uv run --group dev ruff check tools components config dicts emoji
	uv run --group dev mypy --explicit-package-bases tools components config dicts emoji

test: dist
	cp -a /usr/share/opencc/* dist/opencc       2>/dev/null || true
	cp -a /usr/local/share/opencc/* dist/opencc 2>/dev/null || true
	test -f dist/opencc/t2tw.json || (echo "Error: cannot find shared opencc data!" && exit 1)

	mira -C /tmp/mira-cache tests/moran.test.yaml
	mira -C /tmp/mira-cache tests/moran.hint.test.yaml
	mira -C /tmp/mira-cache tests/moran.charset.test.yaml
	mira -C /tmp/mira-cache tests/moran_aux.test.yaml
	rm -rf /tmp/mira-cache

.PHONY: quick all dict chars zrmdb chaifen mdict zrlf opencc update-compact-dicts \
        sync-essay dazhu dist clean lint-python test
