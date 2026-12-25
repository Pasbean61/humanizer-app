# Humanizer 人话

把 AI 腔的文字改回人话的小工具：Mac App，也有一个双击就能用的网页版。

*A small Mac app (and single-file web page) that rewrites AI-sounding text with four open-source "humanizer" skills. [English below](#english).*

![Humanizer 人话 界面](docs/screenshot.png)

## 它能做什么

- **四个技能可选**，原文内置、未改动，也可以交给“自动”来选：

  | 技能 | 适合 | 来源 |
  |---|---|---|
  | Humanizer | 英文通用 | [blader/humanizer](https://github.com/blader/humanizer) |
  | Humanizer-zh | 中文 | [op7418/Humanizer-zh](https://github.com/op7418/Humanizer-zh) |
  | Academic | 英文学术 | [AIScientists-Dev/academic-humanizer](https://github.com/AIScientists-Dev/academic-humanizer) |
  | Sepia | 小说、技术、新闻等多文体 | [Nanako0129/sepia](https://github.com/Nanako0129/sepia) |

- **四档力度**：诊断（只指出问题）、轻改、标准（初稿 → 复查 → 终稿）、深改（逐句重写再复查一轮）。
- **多技能对比**：同一段文字用几个技能各改一遍，挑最好的。
- **逐字对比**：红色是删掉的，蓝色是新加的，另附每处改动的说明。
- **文风样本**：贴一段自己写的文字，改写会模仿你的写法。
- 长文自动分段，历史记录存在本机。

## 使用

需要一个自己的 [Anthropic API Key](https://console.anthropic.com/settings/keys)，按用量付费。第一次打开时会弹出“设置”，粘贴进去即可。

**网页版**（任何系统，只需要 Python 3）

```bash
python3 build.py        # 生成 dist/index.html，用浏览器打开
```

**Mac App**（macOS 12+，需要 Xcode 命令行工具：`xcode-select --install`）

```bash
./build-mac.sh          # 生成 dist/Humanizer 人话.app
```

App 没有经过苹果公证。自己编译的可以直接打开；从别处下载的，第一次要到“系统设置 → 隐私与安全性”点“仍要打开”。

## 隐私

- 没有服务器，没有统计。文字和 Key 只发给 `api.anthropic.com`。
- Mac App 把 Key 存在钥匙串里；网页版存在浏览器的本地存储里，所以别在公用电脑上用网页版。

## 代码结构

```
web/index.src.html     界面和全部逻辑（原生 JS，无依赖）
skills/                四个技能的原文；manifest.json 记录来源仓库、commit 和每个文件的哈希
mac/                   Swift + WKWebView 外壳：窗口、菜单、钥匙串
build.py               校验技能哈希并合成单个网页
build-mac.sh           编译 Mac App（Apple 芯片 + Intel）
```

## English

Humanizer 人话 rewrites AI-sounding text using four MIT-licensed skills, bundled unmodified and checked against their upstream git hashes at build time. Pick a skill and a strength (diagnose, light, standard, deep), compare several skills side by side, and review every change as a word-level diff. The interface is in Chinese; it rewrites both Chinese and English text.

You need your own Anthropic API key. It is stored in the macOS Keychain (Mac app) or in the browser's local storage (web page), and is only sent to `api.anthropic.com`.

```bash
python3 build.py     # web page: dist/index.html
./build-mac.sh       # Mac app: dist/Humanizer 人话.app (macOS 12+, Xcode command line tools)
```

## 许可 / Licence

本项目代码采用 [MIT](LICENSE) 许可。`skills/` 里的技能属于各自作者，同为 MIT 许可，全文见 [THIRD-PARTY-LICENSES.txt](THIRD-PARTY-LICENSES.txt)。

This project's code is MIT-licensed. The skills in `skills/` belong to their authors and are redistributed under their own MIT licences.
