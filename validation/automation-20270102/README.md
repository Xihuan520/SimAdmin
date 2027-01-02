# SimAdmin 云主机隔离自动化验证报告

- 执行时间：2027-01-02（UTC）
- 源码提交：`287d17dd4d1e0ff60dc6ff6e1619e4d6c161a36e`
- 验证目录：`/home/user/SimAdmin-test-automation-20270102`
- 源码目录：`/home/user/SimAdmin-mirror-20270101/work`
- 结果：**功能自动化测试通过；格式检查存在上游存量差异；真机/Modem/运营商链路仍需硬件验收。**

## 1. 隔离方式

未新建或格式化物理分区，也未修改系统盘。所有测试产物均放在数据盘的独立目录中：

- 独立 Rustup/Cargo：`toolchains/`、`cargo-cache/`
- 独立 Rust 构建目录：`target/`
- 独立 pnpm/npm 缓存和 PNPM_HOME：`pnpm-home/`、`pnpm-store/`、`npm-cache/`
- 独立运行数据、SQLite、配置和日志：`runtime/`、`logs/`、`results/`
- 后端测试使用临时 `SIMADMIN_DATA_DIR`、随机高端口和仅监听本机的地址。

API 冒烟测试额外启动了一个临时、无系统服务依赖的 D-Bus Unix Socket。测试结束后自动关闭后端和临时 D-Bus 进程。

## 2. 自动化结果

| 项目 | 结果 | 说明 |
|---|---:|---|
| 安装/卸载脚本 | 通过 | 安装、卸载、架构别名、资产名、fake dpkg/apt/systemctl、失败健康检查和目录隔离均通过。 |
| ARMv7/ARMHF 边界 | 通过 | 架构归一化、目标三元组、VoWiFi/WFC 资产名、ARM64 `lpac` 覆盖拒绝、错误架构和缺 `meta.json` 拒绝均通过。 |
| Rust workspace | 通过 | 最终 `cargo test --workspace --locked --no-fail-fast --jobs 1` 退出码为 0。 |
| 前端依赖安装 | 通过 | pnpm 锁文件校验通过，共 373 个包，安装退出码 0。 |
| ESLint | 通过 | `pnpm run lint` 退出码 0，`--max-warnings 0`。 |
| TypeScript 检查 | 通过 | `pnpm run type-check` 退出码 0。 |
| 生产构建 | 通过 | `pnpm run build:full` 成功，Vite 转换 12,463 个模块并生成 `dist/`。 |
| 后端 API + 静态页面冒烟 | 通过 | 11 项检查全部通过，退出码 0。 |

Rust 测试分布：

- `simadmin` 后端二进制：143 项通过
- `simadmin-agent`：2 项通过
- `simadmin-auth`：3 项通过
- `simadmin-device-core`：5 项通过
- `simadmin-device-runtime`：35 项通过
- `simadmin-notify`：13 项通过
- `simadmin-protocol`：3 项通过
- `simadmin-sms-core`：20 项通过
- 合计：**224 项通过，0 项失败**；文档测试无实际用例。

## 3. 本轮发现并修复的问题

首次 Rust 测试发现 2 个失败：

- `device_network::tests::ddns_interface_selection_uses_default_route_before_bridge_or_loopback`
- `device_network::tests::ddns_interface_selection_uses_ipv6_default_route_per_record_family`

现象是无默认路由的网桥/有线接口，因通用“有线接口”优先级高于蜂窝默认路由，被错误选为 DDNS 出口；IPv4 和 IPv6 均受影响。

修复将“存在默认路由的蜂窝接口”提前到“无默认路由的有线/网桥接口”之前，同时保留 WLAN 默认路由和 WLAN 非默认地址的既有优先策略。补丁：

```text
patches/0001-ddns-prefer-default-route-over-bridge.patch
```

修复后完整 Rust workspace 测试通过。

## 4. API 冒烟覆盖

临时后端使用独立 SQLite、配置和 D-Bus，验证：

1. `GET /api/health`
2. 前端 `index.html` 可由后端静态服务返回
3. 前端主 JavaScript 资源可访问
4. 初始 `GET /api/auth/status`
5. 未设置管理员密码时，受保护接口返回 401
6. `POST /api/auth/setup` 成功并下发会话 Cookie
7. 带 Cookie 查询认证状态为已配置、已认证
8. `GET /api/notifications/config` 返回 200
9. `GET /api/network/interfaces` 返回 200
10. 错误密码登录返回 401
11. 正确密码登录成功并下发新的会话 Cookie

测试没有调用重启、关机、拨号、发短信、写 SIM/eSIM、OTA 安装、备份覆盖或清除数据等会影响真实设备的接口。

## 5. 未覆盖和必须人工验收的能力

云主机没有真实 ModemManager、蜂窝模组、SIM/eSIM、运营商网络、短信中心、语音通道和网络隔离设备，因此以下能力不能仅凭当前结果证明：

- 真实蜂窝注册、拨号、APN、漫游、频段、小区和信号测量
- 短信收发、短信中心、验证码提取和短信转发
- eSIM 下载、启用/禁用、删除、EID/ICCID 与运营商写卡
- VoLTE/IMS、通话、呼叫转移、音量和来电状态
- 真实 WLAN 扫描、连接、忘记网络和热点切换
- OTA 下载、校验、安装、重启、回滚和基带恢复
- 物理网卡、USB 模组、串口、AT/QMI/MBIM 指令和驱动适配
- systemd、udev、开机自启、故障恢复和真实安装脚本的系统级行为

这些项目需要在目标 CPE/UFI 或授权测试机上使用真实 SIM、运营商网络和系统权限完成。当前自动化可以作为构建、契约、状态机、数据库、认证、配置、DDNS 选路和安装器边界的回归基线。

## 6. 格式检查说明

`cargo fmt --all -- --check` 在当前 Rust 1.101.0 工具链下报告了仓库内多处既有格式差异，涉及 `db.rs`、`agent/src/lib.rs` 等未在本次功能修复中修改的文件。为避免大规模无关格式化污染，本轮没有执行全仓 `cargo fmt` 写入；功能补丁本身的新增分支保持了现有代码风格。

## 7. 复现命令

```bash
ROOT=/home/user/SimAdmin-test-automation-20270102
SRC=/home/user/SimAdmin-mirror-20270101/work

bash "$SRC/scripts/tests/test-installers.sh"
bash "$SRC/scripts/tests/test-armv7.sh"

RUSTUP_HOME="$ROOT/toolchains/rustup" \
CARGO_HOME="$ROOT/cargo-cache" \
CARGO_TARGET_DIR="$ROOT/target" \
PATH="$ROOT/cargo-cache/bin:$PATH" \
cargo test --manifest-path "$SRC/Cargo.toml" \
  --workspace --locked --no-fail-fast --jobs 1

bash "$ROOT/scripts/run-frontend-checks.sh"
SIMADMIN_SMOKE_PORT=18125 bash "$ROOT/scripts/run-api-smoke.sh"
```

## 8. 结果文件

- `results/shell-tests-latest.json`
- `results/rust-tests-latest.json`
- `results/frontend-checks-latest.json`
- `results/api-smoke-latest.json`
- `logs/`：各阶段完整日志
- `patches/0001-ddns-prefer-default-route-over-bridge.patch`
