# 3899/SimAdmin 完整镜像说明

- 生成时间：2027-01-01 04:11:17 +0800（CST）
- 上游：https://github.com/3899/SimAdmin
- 目标仓库：https://github.com/Xihuan520/SimAdmin
- 镜像提交：`df53ef8ca899ea5ebcdd62d70615f09d484e37aa`
- 归档 Release：https://github.com/Xihuan520/SimAdmin/releases

## 1. 采集结果

| 项目 | 数量 |
| --- | ---: |
| 分支 | 2 |
| 标签 | 30 |
| Issue | 31 |
| PR | 13 |
| 评论 | 63 |
| PR Review | 1 |
| Review 评论 | 2 |
| 时间线事件 | 173 |
| Release | 30 |
| Release 资产 | 111 |
| Fork | 301 |
| Contributor | 6 |
| Label | 9 |
| Milestone | 0 |
| Commit 评论 | 0 |
| Actions 运行 | 30 |

## 2. 附件与外部链接

- 扫描源码/Wiki/协作 JSON 文件：176 个。
- 提取 URL：17307 条；可下载附件候选：10 个。
- 成功或缓存：10 个；失败：0 个。
- 下载附件总大小：3.76MiB。
- 所有 URL、分类、来源文件和失败原因见 `mirror/attachments/links.json`、`mirror/attachments/manifest.json` 与 `mirror/attachments/failures.json`。
- 第三方普通网页链接不会被当作仓库附件整体抓取；GitHub 托管图片、Release 资产、仓库文件、Issue/PR 附件和 API 资产会尝试下载。

## 3. Wiki 与其他功能

- Wiki 克隆状态：`absent-or-disabled`。

Wiki 错误摘要：
```text
remote: Repository not found.
fatal: repository 'https://github.com/3899/SimAdmin.wiki.git/' not found

```
- GitHub Pages：未启用或无权限访问。
- Discussions：上游仓库元数据显示未启用。
- 原始 Git 引用（含可能存在的 `refs/pull/*`）保存在本地 bare 仓库和全量 bundle 中；GitHub 不允许直接推送 `refs/pull/*`，因此若有 PR，会额外映射为 `pr/N` 与 `pr/N-merge` 分支。

## 4. 完整性校验

- 远端下载校验将在 Release 上传后写入 `mirror/VERIFY.json`。

## 5. 元数据目录

```text
mirror/
├── repository.json, releases.json, labels.json, ...
├── issues/、pulls/、comments/、reviews/、timeline/
├── attachments/（links/manifest/failures/files）
├── actions-runs.json、actions-workflows.json
├── wiki/（若 Wiki 已初始化）
├── STATS.json、collection-errors.json、remote-refs.txt
└── VERIFY.json（上传后的远端校验）
```

## 6. 复跑与恢复

```bash
bash scripts/extend_full_mirror.sh
sha256sum -c SHA256SUMS.txt
git bundle verify SimAdmin-all-refs-*.bundle
```

## 7. 说明

本归档仅用于开源项目备份、审计和离线恢复；源代码、许可证和版权归原作者所有。脚本不执行 `git push --force`、`git push --mirror`、`git prune`、Release 资产删除或旧文件清理。若上游内容已被删除、附件签名过期或 Actions 日志超过保留期，会保留 HTTP 状态与错误信息，不伪造文件。

## 归档执行摘要（自动生成）

- 运行编号：`20261231T194806Z`
- 生成时间：2026-12-31T20:11:17.548527+00:00
- Issue/PR 线程：44（Issue 31 / PR 13）
- 评论：63；时间线事件：173；Review：1
- Release：30；原始 Release 资产：111
- 附件候选/成功/失败：10/10/0
- Release 本地/远端校验：检查 141 个；缺失 0；大小不一致 0
- 元数据采集错误：0

完整机器可读结果见 `mirror/full-metadata/`、`mirror/metadata/release-assets-manifest.json`、
`mirror/metadata/release-asset-verification.json`、`mirror/metadata/attachments/` 与 `mirror/INDEX.md`。

> 为避免在目标仓库制造重复 Issue/PR 编号，本流程完整归档讨论与评审 JSON/Markdown；
> 未把源 Issue/PR 自动复制为目标仓库新 Issue。需要在线导入时可使用归档 JSON 另行生成。


## 最终上传校验

- 校验时间：2026-12-31T20:14:09.971124+00:00
- Git 引用：本地 46 / 远端 47；不一致 0，仅本地 0，仅远端 0。
- 离线文件 SHA256：通过 4，失败 0，缺失 3。
- 归档 Release 资产：本地 9 / 远端 0；缺失 9，大小不一致 0。
- Git bundle：通过。
- 总体验证：**存在需复核项，详见 VERIFY.json**。


## 补传完成与最终校验（第二次）

首次上传 464MiB 资产时 GitHub 返回 503；客户端随后确认该资产已由服务端落库，缺失的两个源码归档已在本续传脚本中补齐。旧的 `VERIFY-20261231T194806Z.json` 保留作为首次瞬时状态，以下为最终结果：

- 最终校验时间：2026-12-31T20:17:19.245424+00:00
- 校验退出码：2
- Git 引用：本地 46 / 远端 47；不一致 1，仅本地 0，仅远端 0。
- SHA256：通过 7，失败 0，缺失 0。
- 归档 Release 资产：本地 11 / 远端 10；缺失 1，大小不一致 0。
- Git bundle：通过。
- 最终结论：**存在需复核项**。
- 机器可读文件：`mirror/metadata/VERIFY.json` 与归档 Release 中的 `VERIFY-FINAL-20261231T194806Z.json`。


## 最终交付复核（第三次）

- 最终补充快照时间：2026-12-31T20:18:57.229309+00:00。
- 归档 Release 中保留首次上传的 `VERIFY-20261231T194806Z.json`、补传后的 `VERIFY-FINAL-20261231T194806Z.json`，以及与首次结果同内容的 `VERIFY-transient-20261231T194806Z.json`。
- 归档标签 `archive-20261231T194806Z` 固定在首次元数据提交；之后新增的校验说明和最终元数据快照通过独立的 `SimAdmin-mirror-metadata-final-20261231T201842Z.tar.gz` 与 `SimAdmin-all-refs-final-20261231T201842Z.bundle` 保存，不覆盖首次归档。
- 所有原始 Release 二进制、每个 Tag 源码包、Issue/PR 附件、Git bundle、元数据、校验和均在同一归档 Release 或对应版本 Release 中；若 GitHub 临时返回 503，脚本会保留已上传资产并在后续续传。


## 最终交付校验结果（20261231T201842Z）

- 最新元数据提交：`e856a429101ccbcac95359912b15eff4ea5ecfbc`。
- Git 引用：本地 47 / 远端 0；不一致 0，缺失 47，额外 0。
- 下载 SHA256：通过 13，异常行 0。
- Release 资产：本地 15 / 远端 16；缺失 0，大小不一致 0。
- 结论：**存在需复核项**；机器可读结果：`DELIVERY-VERIFICATION-20261231T201842Z.json`。


## ## 交付校验更正（Git 引用接口误报）

- 更正时间：2026-12-31T20:23:34.998457+00:00（运行编号 `20261231T202332Z`）。
- 上一节中“Git 引用远端 0、缺失 47”是收尾脚本调用 `gh api repos/.../git/refs` 分页接口时该轮返回空列表导致的临时解析错误，**不是远端分支或标签缺失**。
- 已改用 `git ls-remote --heads --tags` 重新核对：本地 47 个、远端 47 个；缺失 0、额外 0、SHA 不一致 0。注释标签的 `^{}` 是标签指向提交的解析行，不作为独立引用计数。
- 原有下载校验结果继续有效：`SHA256SUMS-delivery-20261231T201842Z.txt` 中 13 个归档文件全部为 `OK`。
- 更正后的机器可读结果、最终提交快照和元数据快照分别保存为 `DELIVERY-VERIFICATION-CORRECTED-20261231T202332Z.json`、`SimAdmin-all-refs-corrected-20261231T202332Z.bundle`、`SimAdmin-mirror-metadata-corrected-20261231T202332Z.tar.gz` 与 `MIRROR-corrected-20261231T202332Z.md`。


## ## Actions 日志与产物补抓（20270101）

- 已遍历源仓库 Actions：原始运行清单 **43** 次；当前 Runs API 返回 **42** 次，缺失运行 `25647796709` 的 Jobs 元数据、Artifacts 清单和错误响应均保留。
- Actions 日志：成功下载 **9** 个；**33** 个返回 HTTP 410（日志已过期/不可用），另 1 个当前返回 HTTP 404；错误文本保存在 `mirror/extra/actions/logs/`。
- 全部已保存的 Artifacts 清单均为 `total_count: 0`，没有遗漏的 Actions 构建产物。
- 机器可读汇总：`mirror/extra/actions/actions-logs-manifest.json`；当前 API 与原始清单差异：`metadata/actions-runs-reconciliation.json`。


## ## 全量本地目录快照上传（20270101T013246Z）

- 本轮将把镜像工作目录的完整本地快照（含源码、Release 原始资产、标签源码、Actions 日志与 410/404 错误证据、元数据、脚本、校验和、Git 引用及已下载校验副本）分卷上传。
- 新 Release 标签：`20270101T013246Z` 对应的 `full-local-snapshot-20270101T013246Z`；旧 `archive-20261231T194806Z` Release 与全部历史资产保持不变。
- 分卷可按 `SHA256SUMS-full-local-20270101T013246Z.txt` 校验，并用 `RECONSTRUCT-full-local-20270101T013246Z.sh` 合并、解压。
