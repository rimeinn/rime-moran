"""將各組件的 recipe.toml 合併爲分發版的 catalog.toml。"""

import json
import sys
import tomllib
from dataclasses import dataclass
from graphlib import TopologicalSorter
from pathlib import Path


@dataclass
class Recipe:
    path: Path
    name: str
    dependencies: list[str]
    source: set[str]
    assets: set[str]
    exclude: set[str]


def read_recipe(path: Path) -> Recipe:
    with path.open("rb") as file:
        data = tomllib.load(file)

    recipe = data["recipe"]
    install = data.get("install", {})
    # 組件用自身的 id，full.recipe.toml 等組合配方用檔名。
    if path.name == "recipe.toml":
        name = recipe["id"]
    else:
        name = recipe.get("id", path.name.removesuffix(".recipe.toml"))

    files = install.get("source", []) + install.get("assets", [])
    if len(files) != len(set(files)):
        raise ValueError(f"{path}: duplicate install path")
    return Recipe(
        path=path,
        name=name,
        dependencies=recipe.get("dependencies", []),
        source=set(install.get("source", [])),
        assets=set(install.get("assets", [])),
        exclude=set(install.get("exclude", [])),
    )


def load_recipes(paths: list[Path]) -> dict[str, Recipe]:
    recipes: dict[str, Recipe] = {}
    owners: dict[str, Path] = {}
    for path in paths:
        recipe = read_recipe(path)
        if recipe.name in recipes:
            other = recipes[recipe.name].path
            raise ValueError(f"Duplicate recipe {recipe.name}: {other} and {path}")
        recipes[recipe.name] = recipe

        for filename in recipe.source | recipe.assets:
            if filename in owners:
                raise ValueError(f"Duplicate file {filename}: {owners[filename]} and {path}")
            owners[filename] = path
    return recipes


def expand_dependencies(recipes: dict[str, Recipe]) -> None:
    """分發版沒有組件目錄，將每個配方所需的檔案直接列入安裝清單。"""
    components = {}
    for recipe in recipes.values():
        if recipe.path.name == "recipe.toml":
            components[recipe.path.parent.resolve()] = recipe.name

    dependencies: dict[str, list[str]] = {}
    for name, recipe in recipes.items():
        dependencies[name] = []
        for ref in recipe.dependencies:
            if ref.startswith(":"):
                target = ref[1:]
            else:
                directory = (recipe.path.parent / ref).resolve()
                if directory not in components:
                    raise ValueError(f"{recipe.path}: unknown component directory {ref}")
                target = components[directory]
            if target not in recipes:
                raise ValueError(f"{recipe.path}: unknown dependency {ref}")
            dependencies[name].append(target)

    # 先處理被依賴的組件，合併時其中已包含所有間接依賴。
    for name in TopologicalSorter(dependencies).static_order():
        recipe = recipes[name]
        for target in dependencies[name]:
            dependency = recipes[target]
            recipe.source.update(dependency.source)
            recipe.assets.update(dependency.assets)
            recipe.exclude.update(dependency.exclude)


def format_recipe(recipe: Recipe) -> str:
    lines = [f"[recipes.{recipe.name}.install]"]
    rules = {"source": recipe.source, "assets": recipe.assets}
    # Plum 會爲空的分類套用預設規則。兩類都已有明確清單時，無須排除預設檔案。
    if not recipe.source or not recipe.assets:
        rules["exclude"] = recipe.exclude

    for key, files in rules.items():
        if not files:
            continue
        lines.append(f"{key} = [")
        for filename in sorted(files):
            lines.append(f"  {json.dumps(filename, ensure_ascii=False)},")
        lines.append("]")
    return "\n".join(lines)


def main() -> None:
    recipes = load_recipes([Path(arg) for arg in sys.argv[1:]])
    expand_dependencies(recipes)
    catalog = "\n\n".join(format_recipe(recipes[name]) for name in sorted(recipes))
    assert tomllib.loads(catalog)["recipes"].keys() == recipes.keys()
    print(catalog)


if __name__ == "__main__":
    main()
