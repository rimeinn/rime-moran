# Moran dicts

There are two kinds of dicts in the repo:
- "compact": it contains the "primary" auxcode for each word, e.g. `moran.base.dict.yaml`
- "codeless": it does not contain auxcode, e.g. `moran.words.dict.yaml`

After updating the `chars` component, make sure to update "compact" dicts.

```
# Update the embedded auxiliary codes in the dicts.
make update-compact-dicts

# Fetch recent rime-essay fixes
make sync-essay
```
