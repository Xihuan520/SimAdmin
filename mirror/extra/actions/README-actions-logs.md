# GitHub Actions 日志与产物核查

- 本地原始 Actions 清单包含 **43** 次运行；当前上游 Runs API 返回 **42** 次，缺失运行的元数据和 Jobs JSON 仍保留在 `runs/`。
- 日志抓取结果：成功 **9** 个，失败/已过期 **34** 个；失败响应保存在 `logs/*.http-error.txt`。
- 已保存的 Artifacts 清单均显示 `total_count: 0`，因此没有可下载的 Actions 构建产物。
- 每个运行的日志若可下载，保存为 `logs/<run_id>.zip`；不可用的日志保留 HTTP 状态和错误文本。
- 本目录只追加/补抓，不删除历史运行元数据。
