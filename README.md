<div align="center">

<img src="docs/assets/logo.svg" width="88" height="88" alt="super-board 看板標誌">

<h1>super-board</h1>

<p><strong>把任務移到 Ready，看板就會自動開發、測試、審查，通過檢查後合併 PR。</strong></p>

<p>9 個技能（手動執行 5 個，看板自動執行 4 個） · 9 個指令 · 6 個防護掛鉤</p>

<p>
<img alt="版本" src="https://img.shields.io/badge/version-3.3.0-1f883d?style=flat-square">
<img alt="執行環境" src="https://img.shields.io/badge/Claude%20Code-skills-d97757?style=flat-square">
<img alt="授權條款" src="https://img.shields.io/badge/license-MIT-0969da?style=flat-square">
</p>

<p><a href="https://erictechpro.github.io/super-board/"><strong>🌐 上游專案網站</strong></a></p>

<p>⭐ 覺得實用就幫專案加顆星 · <a href="https://www.skool.com/erictech">加入社群，參加每週直播或取得設定協助</a> · <a href="https://youtu.be/aggJvNZxfKA">▶ 觀看操作示範</a></p>

<p><a href="#install">安裝</a> · <a href="#quick-start">快速開始</a> · <a href="#how-it-works">運作方式</a> · <a href="#skills">技能</a> · <a href="#commands">指令</a> · <a href="#guards--hooks">防護機制</a></p>

</div>

<p align="center"><a href="https://erictechpro.github.io/super-board/skill-map/"><img src="docs/assets/skill-map.png" alt="開啟互動式技能地圖" width="100%"></a></p>
<p align="center"><sub>點選地圖開啟互動版，可縮放、平移或查看節點。</sub></p>

這是 [Eric Tech 的 super-board](https://github.com/EricTechPro/super-board) 台灣正體中文版。九個技能預設用台灣正體中文（zh-TW）提問、說明進度及撰寫報告。你可以指定其他語言。指令、看板欄位、固定英文標記和機器解析格式維持原樣。

<a id="install"></a>
## 安裝

開始前請確認以下設定。

- [ ] 安裝 Claude Code 和 GitHub CLI，執行 `gh auth refresh -s project,read:project,repo` 授權存取看板。
- [ ] 在 `/config` 開啟動態工作流程。詳見[執行後端](docs/super-board/README.md#backends)。
- [ ] 在設定檔填入專案的 `verify_commands`，供合併前驗證使用。詳見[設定說明](docs/super-board/README.md#setup-notes)。

在專案目錄執行下列指令，預設下載 `djpken/super-board` 的 `main` 分支。

```bash
curl -fsSL https://raw.githubusercontent.com/djpken/super-board/main/get.sh | bash
```

也可以在 Claude Code 安裝外掛。

```
/plugin marketplace add djpken/super-board
/plugin install super-board@super-board
```

> [!NOTE]
> 外掛只包含技能。執行 `/super-board:super-board onboard`，讓 🔍 Checks 補裝防護掛鉤、腳本與工作流程。安裝程式會檢查 Claude Code、`gh`、`jq`、Bash 3.2 以上版本及 Python 3.9 以上版本。

### 安全性檢查

| 技能 | 執行時機 | 檢查範圍 |
|---|---|---|
| [`pr-security-review`](skills/pr-security-review/README.md) | QA 會檢查每個 PR。發現漏洞就退回 Build。 | 比對 PR 與基底分支，只回報有充分證據且可利用的漏洞。移植自 Anthropic 的 [claude-code-security-review](https://github.com/anthropics/claude-code-security-review)。 |
| `security-audit` | 只在你執行 `/security-audit` 時啟動。 | 深入檢查整個儲存庫。安裝時透過 `npx skills` 下載 Cloudflare 的 [security-audit-skill](https://github.com/cloudflare/security-audit-skill)。 |

使用 `--no-helper-skills` 可略過下載輔助技能，之後再用 `/super-board onboard` 補裝。Claude Code 內建的 `/security-review` 維持原樣。

使用 Codex 或 OpenCode 時，請先查看[支援環境](docs/hosts.md)的測試版本、登入方式與限制。

若開啟執行後校準，選定的任務完成且通過驗證後，可交由已安裝的 `calibrate` 更新明確授權的既有技能原始檔。套件未內附私人技能。詳見[執行後校準](skills/super-board/references/calibration.md)。

<a id="quick-start"></a>
## 快速開始

### 1. 在專案目錄安裝

```bash
curl -fsSL https://raw.githubusercontent.com/djpken/super-board/main/get.sh | bash
```

### 2. 在 Claude Code 設定看板

```
/super-board onboard
```

依序完成環境檢查、GitHub、看板、分支、AGENTS.md、政策、錯誤來源及最後確認。按 <kbd>Enter</kbd> 採用建議值。

### 3. 開始處理任務

將 `my-app` 換成設定時指定的看板代號，再把待處理的卡片移到 `Ready`。

```
/super-board run my-app
```

看板會自動處理佇列中的卡片，直到清空或遇到阻礙。

<a id="how-it-works"></a>
## 運作方式

已有明確需求、只有初步構想，或正在處理錯誤？[任務分流規則](docs/super-board/routing.md)說明各種情況適用的指令，以及只有 1 至 5 張工單時，何時該用 `/implement-spec`。

<p align="center"><a href="https://youtu.be/aggJvNZxfKA"><img src="https://i.ytimg.com/vi/aggJvNZxfKA/maxresdefault.jpg" alt="觀看 Eric Tech 的 YouTube 示範" width="100%"></a></p>
<p align="center"><a href="https://youtu.be/aggJvNZxfKA"><strong>▶ 觀看影片《I Built a Self-Improving Software Factory》</strong></a></p>

<a id="skills"></a>
## 技能

**9 個技能（手動執行 5 個，看板自動執行 4 個）**。搭配 [Matt Pocock 的技能](https://github.com/mattpocock/skills)、ponytail、impeccable、humanizer、[Anthropic 的安全審查](https://github.com/anthropics/claude-code-security-review)及 [Cloudflare 的 security-audit](https://github.com/cloudflare/security-audit-skill) 使用。

<!-- skills:start -->
**手動執行（5 個技能）**

| 技能 | 用途 |
|---|---|
| [`/super-board`](skills/super-board/README.md) | 分批安排卡片，依序執行 Build、QA、Review，通過檢查後合併。 |
| [`/super-collect`](skills/super-collect/README.md) | 找出並驗證問題，整理成報告供 /to-spec 和 /to-tickets 使用。 |
| [`/ui-refine-loop`](skills/ui-refine-loop/README.md) | 反覆檢查並改善單一頁面或元件的設計。 |
| [`/visual`](skills/visual/README.md) | 用單頁 HTML 圖解分支變更、計畫或程式碼結構。 |
| [`/git-sync`](skills/git-sync/README.md) | 依變更目的分批提交，拉取並合併遠端變更，再推送並回報結果。 |

**看板自動執行（4 個技能）**

| 技能 | 用途 |
|---|---|
| [`/super-build`](skills/super-build/README.md) | 建立獨立工作樹，以最小的安全變更完成需求，執行測試並開立草稿 PR。 |
| [`/super-qa`](skills/super-qa/README.md) | 收集測試證據與截圖，檢查測試缺口，必要時退回 Build。 |
| [`/super-review`](skills/super-review/README.md) | 獨立審查變更，複查先前發現的問題，確認是否符合合併條件。 |
| [`/pr-security-review`](skills/pr-security-review/README.md) | 由 super-qa 檢查每個 PR 的差異，只要發現安全漏洞，QA 就不通過。 |
<!-- skills:end -->

點選技能名稱即可閱讀個別說明。新增技能時，請撰寫 `SKILL.md` 與 `README.md`，在 `skills/families.json` 登記後執行 `python3 scripts/super-board-readme-sync.py` 更新表格。

<a id="commands"></a>
## 指令速查

```
/super-board onboard          # 完成八步驟設定，可接續上次進度
/super-board lint             # 找出模糊的驗收條件
/super-board status           # 唯讀查看目前狀態
/super-board run <slug>       # 處理指定看板的待辦卡片
/super-board stop             # 停止執行中的代理
/super-collect [source]       # 查找問題，整理成報告交給 /to-spec
/ui-refine-loop <route>       # 反覆改善單一頁面
/visual [recap|plan|path]     # 產生單頁 HTML 圖解
/git-sync                     # 提交、拉取並推送變更
```

常用選項包括 `run --low|--high`、`run --codex[=<model>]` 和 `super-collect --since 30d`。

<a id="guards--hooks"></a>
## 防護機制與掛鉤

安裝後掛鉤會自動執行，使用 Python 標準函式庫，輸入與輸出均為 JSON。

| 機制 | 功能 |
| --- | --- |
| [guard-worktree-path](hooks/guard-worktree-path.py) | 限制 `git worktree add` 只能在 `.claude/worktrees/` 下建立工作樹。 |
| [guard-secrets](hooks/guard-secrets.py) | 阻擋讀取或透過管線傳送 dotenv、SSH 金鑰及憑證檔。可用 `super-board-env-check.sh` 查看變數名稱。 |
| [guard-key-literals](hooks/guard-key-literals.py) | 阻擋寫入疑似有效的 API 金鑰，並標示既有金鑰。 |
| [guard-delete-outside](hooks/guard-delete-outside.py) | 阻擋 `rm`、`find -delete` 和 `git clean` 刪除專案外的內容、`~` 或 `/`。 |
| [guard-protected-push](hooks/guard-protected-push.py) | 在 `onboard` 或用 `install.sh --protect-main` 啟用，禁止直接或強制推送至 main、master 或基底分支。 |
| [README 同步](scripts/super-board-readme-sync.py) | pre-commit 和 PostToolUse 掛鉤會同步技能表格。 |
| [cleanup-wt](hooks/cleanup-wt.py) | 每次合併後及工作階段開始時，清除已合併的工作樹和分支，並留下復原檔。 |
| [合併檢查](scripts/super-board-merge-gate.sh) | 鎖定已審查的提交，搭配最新基底執行 `verify_commands`。驗證通過後依 `merge_policy` 合併並執行獲准的資料庫遷移。未設定驗證指令時會中止設定。 |

## 模型

系統先用成本較低的模型評估每張卡片的難度，再依執行選項選擇模型。加上 `--codex` 時，所有階段都使用 Codex GPT 模型。

| 指令 | 分級模型 | 簡單 | 中等 | 困難 |
| --- | --- | --- | --- | --- |
| `/super-board run` | Haiku 4.5 | Sonnet 5.5 | Opus 5.5 | 目前工作階段的模型 |
| `/super-board run --low` | Haiku 4.5 | Haiku 4.5 | Sonnet 5.5 | Opus 5.5 |
| `/super-board run --high` | Sonnet 5.5 | Opus 5.5 | Opus 5.5 | Opus 5.5 |
| `/super-board run --codex` | gpt-6-luna | gpt-6.1-sol | gpt-6.1-sol | gpt-6-astra |
| `/super-board run --codex --low` | gpt-6-luna | gpt-6-luna | gpt-6.1-sol | gpt-6.1-sol |
| `/super-board run --codex --high` | gpt-6-luna | gpt-6-astra | gpt-6-astra | gpt-6-astra |

`/super-board run --codex=<model>` 會略過分級，所有卡片都使用指定模型。

在 Codex 中會自動選用 Codex 模型。Codex 會從 `.agents/skills/` 載入技能，支援符號連結。確認該目錄下有 `super-board`，再輸入 `$super-board run`。

## 撰寫規範

本套件與安裝套件的專案都採用相同的[撰寫規範](https://erictechpro.github.io/super-board/writing-standard/)，涵蓋提交訊息、工單、PR 說明與留言。

<details>
<summary><strong>從 2.x 升級</strong></summary>

1. 重新執行安裝指令。
2. 執行 `/super-board onboard`，第一步會備份並升級。
3. 先在看板副本上測試 `board-migrate --dry-run`。

[完整升級說明](RELEASE-NOTES.md#upgrading-from-2x)

</details>

## 致謝

MIT © Eric Tech ([LICENSE](LICENSE)). 本專案採用 [obra/superpowers](https://github.com/obra/superpowers), [mattpocock/skills](https://github.com/mattpocock/skills), [BuilderIO/skills](https://github.com/BuilderIO/skills) 及 [tt-a1i/archify](https://github.com/tt-a1i/archify)。 `pr-security-review` 移植自 [anthropics/claude-code-security-review](https://github.com/anthropics/claude-code-security-review) (MIT © 2025 Anthropic, [授權聲明](skills/pr-security-review/LICENSE))。`security-audit` 來自 [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) (MIT © 2025-2026 Cloudflare, Inc.)，安裝時從原始儲存庫下載，未隨套件附上。

---

<p align="center">
<a href="https://erictechpro.github.io/super-board/">上游網站</a> ·
<a href="https://erictechpro.github.io/super-board/skill-map/">技能地圖</a> ·
<a href="https://erictechpro.github.io/super-board/writing-standard/">撰寫規範</a> ·
<a href="https://erictechpro.github.io/super-board/onboarding/">設定模擬器</a> ·
<a href="https://erictechpro.github.io/super-board/impeccable/">Impeccable 地圖</a> ·
<a href="https://erictechpro.github.io/super-board/pstack/">pstack 地圖</a> ·
<a href="https://erictechpro.github.io/super-board/security-audit/">安全稽核地圖</a> ·
<a href="RELEASE-NOTES.md">版本說明</a> ·
<a href="RELEASING.md">發布檢查</a> ·
<a href="https://youtu.be/nX_bGyIOFM4">YouTube 示範</a>
</p>
<p align="center"><sub>原作者 Eric Tech</sub></p>

### 確認執行代理可用的技能

設定和派工時，系統會檢查目前 Claude 或 Codex 環境能否讀到非空的 `SKILL.md`。缺少必要技能時，系統會在認領卡片或啟動代理前停止。鎖定檔或其他外掛快取無法取代技能檔。

`scripts/super-board-skills-ready.py` 管理各階段的相依技能、覆寫設定與兩種 ponytail 備援方案。QA 必須有內附的 `pr-security-review`，缺少選用的 Cloudflare `security-audit` 仍可執行。即使設定時檢查全部輔助技能未通過，個別卡片仍可能符合執行條件。唯讀檢查不會安裝技能。明確要求 `onboard` 修復後，系統會在安裝後重新檢查檔案。

命令列接受 `--home <fixture-home>` 和 `--catalog <active-skills.json>`。啟動程式也可透過 `SUPER_BOARD_SKILLS_HOME` 和 `SUPER_BOARD_SKILLS_CATALOG` 取得相同清單，兩者都不會切換實際執行環境。清單格式如下。

```json
{"host":"codex","skills":[{"name":"vendor:skill","path":"/exact/SKILL.md","enabled":true,"scope":"project","project_root":"/exact/project"}]}
```

使用者層級的技能請設定 `"scope":"user"`。補齊技能後，請手動重新啟動。檢查只確認技能檔可用，未驗證內容或外部工具。
