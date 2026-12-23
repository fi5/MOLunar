# MOLunar 项目规则

## 发版与 Homebrew Cask 同步规范

每次发布新版本 `vX.Y.Z` 时，必须完整执行以下流程：

1. **更新默认版本号**：同步更新 `scripts/build_app.sh` 与 `scripts/build_dmg.sh` 中的默认 `APP_VERSION`。
2. **本地验证与打标**：执行 `swift test`、构建并验证本地产物，提交代码并打标签 `vX.Y.Z`。
3. **推送触发发布**：将 `main` 分支与 `vX.Y.Z` 标签推送至 `origin`，等待 `.github/workflows/release.yml` 完成 Universal DMG（`MOLunar-vX.Y.Z.dmg`）构建并发布 GitHub Release。
4. **必须同步更新 Homebrew Cask（`Casks/molunar.rb`）**：
   - 从已发布的 GitHub Release 下载 `MOLunar-vX.Y.Z.dmg` 计算 `sha256`（禁止使用本地单架构构建产物的哈希）：
     ```bash
     curl -fsSL "https://github.com/fi5/MOLunar/releases/download/vX.Y.Z/MOLunar-vX.Y.Z.dmg" | shasum -a 256
     ```
   - 更新 `Casks/molunar.rb` 中的 `version` 与 `sha256`。
   - 提交 `chore: update Homebrew cask to vX.Y.Z` 并推送到 `origin main`。
