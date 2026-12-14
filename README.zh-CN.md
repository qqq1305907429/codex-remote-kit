# codex-remote-kit

一套 PowerShell 工具包：在 Windows 电脑上跑 AI 编程 CLI（Muse、Gemini CLI），
通过 Tailscale + SSH 从别处远程控制它们；并提供一个小巧的 agent 状态文件格式，
供桌面显示设备与伴侣终端读取。

适用场景：主力开发机是家里的 Windows 电脑，但你想在另一台电脑、手机或桌面
伴侣设备上启动、监看和指挥编码 agent 任务，又不想把 RDP 暴露到公网。

## 功能

| 脚本 | 用途 |
| --- | --- |
| `scripts/Test-CodexRemote.ps1` | 只读体检：Codex/Gemini CLI 版本、OpenSSH Server 状态、Tailscale 状态、桌面版检测、HachimoDock 管理端检测。生成文本报告（可选 JSON），不装任何东西、不读 token 内容。 |
| `scripts/Install-CodexRemote.ps1` | 引导式安装：安装并启动 Windows OpenSSH Server 功能、设为自动启动、校验 Codex CLI 版本，并打印 Tailscale 登录与密钥登录的后续步骤。支持 `-WhatIf` 预览。 |
| `scripts/Write-AgentStatus.ps1` | 写出 `agent-status.json`（agent、状态、当前任务、时间戳），供其他工具轮询。 |
| `scripts/Read-AgentStatus.ps1` | 读取并友好显示 `agent-status.json`，并提示状态是否过期。 |

## 快速开始

在 Windows 电脑上以管理员身份打开 PowerShell：

```powershell
# 1. 先看缺什么（只读）
.\scripts\Test-CodexRemote.ps1

# 2. 预览将要做的改动，再正式执行
.\scripts\Install-CodexRemote.ps1 -WhatIf
.\scripts\Install-CodexRemote.ps1

# 3. 给桌面显示设备发布 agent 状态
.\scripts\Write-AgentStatus.ps1 -Agent codex -State working -Task "重构解析器"
.\scripts\Read-AgentStatus.ps1
```

之后在另一台设备上经 Tailscale 网络连接：

```powershell
ssh <windows-用户名>@<tailscale-ip>
codex --version
```

完整步骤（含密钥登录、把 SSH 限制在 Tailscale 网卡上）见
[docs/setup-tailscale-ssh.md](docs/setup-tailscale-ssh.md)。

## Agent 状态格式

`agent-status.json` 是一个刻意保持简单稳定的格式，见
[docs/agent-status-format.md](docs/agent-status-format.md)。它让小型常开显示设备
（例如 HachimoDock 这类 ESP32 桌面伴侣）和手机小组件能显示编码 agent 是空闲、
工作中、等待输入还是已完成，无需经过云端。见
[docs/hachimodock.md](docs/hachimodock.md)。

## 要求

- Windows 10/11，PowerShell 5.1+（脚本避开 PowerShell 7 专有语法）
- Muse 和/或 Gemini CLI 已由你本人安装并登录
- Tailscale 账号（免费档足够），或任何你信任的私有网络

## 安全说明

- `Test-CodexRemote.ps1` 从不读取 token 或凭据文件内容，只检查登录文件是否存在。
- `Install-CodexRemote.ps1` 会改变系统状态（安装 OpenSSH Server 功能并启动服务），
  请先用 `-WhatIf` 预览。
- 登录、验证码、API Key 始终由你本人处理，脚本不会索取或传输凭据。
- SSH 只应经私有网络（Tailscale）可达，不要把 22 端口转发到公网。

## 状态

早期但可用（v0.1.0）。体检脚本为只读设计并有 Windows CI 语法检查覆盖；
安装脚本遵循微软官方的 OpenSSH Server 功能安装流程。特别欢迎 Windows
10/11 真实环境的反馈，见 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 许可证

MIT，见 [LICENSE](LICENSE)。
