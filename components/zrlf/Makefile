.PHONY: all clean
.DELETE_ON_ERROR:

all: zrlf.dict.yaml

zrlf.dict.yaml: gen_zrlf.py data/zrlf.txt ../chars/utils.py ../chars/source/chars.txt
	uv run --directory ../.. python -m components.zrlf.gen_zrlf > $@

clean:
	rm -f zrlf.dict.yaml
