.PHONY: update-compact-dicts sync-essay

update-compact-dicts:
	$(MAKE) -C ../components/chars zrmdb
	./update_compact_dicts.sh no .

sync-essay:
	uv run --directory .. python -m dicts.sync_essay
