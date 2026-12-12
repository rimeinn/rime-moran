.PHONY: dazhu clean

dazhu:
	$(MAKE) -C ../chars chars chaifen
	$(MAKE) -C ../zrlf
	$(MAKE) -C ../../orthography/opencc
	uv run dazhu.py > ../../dazhu-hant2s.txt
	uv run dazhu.py -c='' > ../../dazhu-hant.txt
	uv run dazhu.py -c='' --dict moran_fixed_simp.dict.yaml > ../../dazhu-hans.txt

clean:
	rm -f ../../dazhu-hant2s.txt ../../dazhu-hant.txt ../../dazhu-hans.txt
