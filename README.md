[English](README-en.md)

<h1 align="center">魔然 Rime 輸入方案</h1>

<p align="center">
<a href="https://github.com/rimeinn/rime-moran/issues"><img src="https://img.shields.io/badge/%E6%AD%A1%E8%BF%8E-%E5%8F%83%E8%88%87%E8%B2%A2%E7%8D%BB-1dd3b0?style=for-the-badge&logo=github"/></a>
<a href="https://moran.rimeinn.org/demo/"><img src="https://img.shields.io/badge/Fcitx5-線上試用-1dd3b0?style=for-the-badge&logo=github"/></a>
</p>

授權協議：完整的方案發行依 [GPL v3](https://www.gnu.org/licenses/gpl-3.0.en.html) 協議發佈。若某文件中另有說明，則該文件可依對應許可協議再發行。

---

配方：℞ `rimeinn/rime-moran@trad` 傳承字版 ([線上試用](https://moran.rimeinn.org/demo/))

配方：℞ `rimeinn/rime-moran@simp` 簡化字版 ([線上試用](https://moran.rimeinn.org/zh-Hans/demo/))

> 用 Plum 2 可按組件安裝。例如，`rime install rimeinn/rime-moran@main:fixed variant=hans` 安裝簡化字字詞模式及其依賴。省略 `variant` 時使用傳承字。在開發目錄中須先執行 `make quick`。

本項目爲基於自然碼（雙拼和輔助碼）的、原生支持傳承字的 Rime 方案，簡稱「魔然」。它試圖在「漢字字形」、「效率和確定性」與「輸入體驗」之間取得平衡。具有[多種模式](https://github.com/rimeinn/rime-moran/wiki/%E5%90%84%E8%BC%B8%E5%85%A5%E6%A8%A1%E5%BC%8F%E8%AA%AA%E6%98%8E)、[五重反查](https://github.com/rimeinn/rime-moran/wiki/%E6%95%99%E7%A8%8B#%E5%85%B6%E4%BA%94%E6%9B%B0%E4%BA%94%E9%87%8D%E5%8F%8D%E6%9F%A5)、八萬字、百萬詞庫和多種快捷輸入功能。詳情請參閱[本項目維基](https://github.com/rimeinn/rime-moran/wiki)。

> [!TIP]
> 如果您需要高質量的日語和韓語混輸體驗，請參閱 [rime-mkm](https://github.com/rimeinn/rime-mkm) 項目。

> [!TIP]
> 如果您對其他音碼或其他輔助碼感興趣，可參閱 [魔龍（rime-molong）](https://github.com/rimeinn/rime-molong) 項目。

魔然是開放的、[社區維護](https://moran.rimeinn.org/book/misc/acknowledgement.html)的項目。它的樣貌由每一位輸入者定義，歡迎提交 PR 或 Issue。

- [瞭解更多](https://moran.rimeinn.org)

| 簡快碼                              | 整句輔助模式                             |
|-------------------------------------|------------------------------------------|
| ![簡快碼](./etc/screenshot-bql.png) | ![整句輔助碼](./etc/screenshot-poem.png) |

**輔助碼篩選模式**

https://github.com/user-attachments/assets/ca8a8c1f-d076-47de-94b0-4e935a99a516

# 方案維護

main 分支可使用如下命令進行日常維護：

```bash
make quick                           # 生成碼表及 OpenCC 資料
rime install                         # 安裝本地傳承字版
make dict                            # 更新詞庫中的輔助碼
make dist                            # 產生純淨方案到 ./dist 目錄下
make dist DESTDIR=~/Library/Rime     # 將方案拷貝到 DESTDIR
make test                            # 執行單元測試
./make_simp_dist.sh                  # 產生簡體版方案到 ./dist 目錄下
```

修改 YAML、Lua 或配方後，重新執行 `rime install` 即可。若修改了生成器的輸入資料，請先執行 `make quick`。也可單獨安裝組件及其依賴，例如 `rime install ./components/fixed`。
