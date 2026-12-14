# CONTRIBUTING

Thanks for your interest in developing rime-moran!  This file contains
some guidance for you to get started.  This is a short file, so I
recommend reading all of it.

In order to facilitate ease of maintainship and distribution, the
project is highly modularized, and structured around a concept called
"recipe".  Think of a "recipe" as a "module".

Please also see the manual:
+ Setup dev environment: https://moran.rimeinn.org/book/develop/setup.md
+ Common dev tasks: https://moran.rimeinn.org/book/develop/cheatsheet.md
+ Schemagen.py usage: https://moran.rimeinn.org/book/develop/schemagen/index.md

## Structure

- `lib`: Common plugin scripts
- `components`: User-visible components (schemas)
- `common`: Common config infrastructure for rime-moran
- `config`: Extra config files, including custom prelude
- `dicts`: Dictionaries
- `emoji`: Emoji
- `orthography`: Chinese variants data

The `README`s in those component directories may contain further
guidance, which see.

There are two sets of catalogs. See "Plum Catalogs" below.

## Development

- [uv](https://docs.astral.sh/uv/) (and Python)
- [rime-cli](https://github.com/lotem/rime-cli/tree/master)
- make, Perl 5, and other Unix tools
- [mira](https://github.com/rimeinn/mira) (for testing)
- `opencc_dict`, etc.

For local development: the whole repository is managed as a
`recipe.toml` which simply pulls in all the components:

```bash
make quick            # generate required artifacts
rime install .        # install all rime-moran components
rime install ./config # install custom default.yaml, etc.
```

After making local changes, you can directly update your local Rime's
config files.

### Make a distribution

```bash
make dist            # generate a flat traditional distribution under ./dist
./make_simp_dist.sh  # generate a flat simplified distribution under ./dist
```

### Make a change

- Commit message format `KEYWORD(AREA): one-line summary`.
  + ACTION: `fix`, `feat`, `enh` (enhancement), `test`, `docs`, `dict`...
  + AREA (optional): `chars`, `lua`, ...
