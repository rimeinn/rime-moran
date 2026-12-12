inputs := source/chars.txt source/moran_chai.txt utils.py
python := uv run --directory ../.. python -m

.PHONY: all chars zrmdb chaifen opencc mdict clean
.DELETE_ON_ERROR:

all: chars zrmdb opencc
chars: moran.chars.dict.yaml
zrmdb: lua/zrmdb.txt
chaifen: opencc/moran_chaifen.txt

moran.chars.dict.yaml: $(inputs) source/chars.dict.yaml gen_chars.py ../../tools/zrmify.py
	$(python) components.chars.gen_chars > $@

lua/zrmdb.txt: $(inputs) gen_zrmdb.py
	$(python) components.chars.gen_zrmdb > $@

opencc/moran_chaifen.txt: $(inputs) gen_chaifen_filter.py
	$(python) components.chars.gen_chaifen_filter > $@

opencc: chaifen
	$(MAKE) -C opencc

mdict: ../../moran.mdd ../../moran.mdx

../../moran.mdd: mdict/main.css
	uv run mdict -a mdict $@

../../moran.mdx: $(inputs) gen_mdx.py ../../tools/zrmify.py
	$(python) components.chars.gen_mdx moran.mdx

clean:
	$(MAKE) -C opencc clean
	rm -f moran.chars.dict.yaml opencc/moran_chaifen.txt lua/zrmdb.txt
	rm -f ../../moran.mdd ../../moran.mdx
	rm -rf ../../mdict-out
