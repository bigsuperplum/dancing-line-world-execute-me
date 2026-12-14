# world.execute(me); — Godot Line 私有试玩版

基于 Godot 4.7（Godot Line 模板）制作的自制《跳舞的线》风格关卡，曲目为 Mili — *world.execute(me);*（全长 `206.08s`、`564` 处采音转折、`10` 颗钻石、`3` 顶皇冠）。

> **私有小范围试玩声明**：本仓库仅供受邀好友私有试玩交流。原曲音频受版权保护（来源详见 [Levels/WorldExecuteMe/SOURCES.md](Levels/WorldExecuteMe/SOURCES.md)），请勿公开分发含音频的仓库、Release 压缩包或网页链接。

## 游玩方式

### 1. Windows 桌面版（推荐，画质与延迟最佳）
1. 前往本仓库 **Releases** 下载 `WorldExecuteMe-Windows-x64.zip` 并解压；
2. 双击 `WorldExecuteMe.exe` 即可游玩（如 Windows Defender SmartScreen 提示未签名应用，点击“更多信息 → 仍要运行”）。

### 2. 网页直玩版（电脑 / 平板 / 手机浏览器）
- 直接打开受邀网页链接即可免安装游玩（首次加载需下载约 25–35 MB 资源并编译 WebGL 2.0 着色器，请稍候数秒）；
- 移动端支持原生触屏点击转向与右上角暂停/校准菜单，自动适配 20:9、9:16、4:3、16:9、21:9 全尺寸视口。

## 操作说明

| 操作 | 桌面端（键鼠） | 移动端 / 平板（触屏） |
| :--- | :--- | :--- |
| 开始 / 转向 | 鼠标左键 / `空格` / `Enter` | 点击屏幕任意空白处 |
| 暂停 / 菜单 | `Esc` | 右上角半透明暂停按钮 |
| 音画延迟微调 | `←` / `→`（每次 `±5 ms`） | 开始页或暂停菜单内 `±5 ms` 按钮 |
| 重开本局 | `R` | 暂停菜单「重开」 |
| 从失误前安全点续练 | `C` | 暂停菜单 / 结算页「续练」 |
| 自动演示（Autoplay） | `A` 或开始页开关 | 开始页 / 暂停菜单开关 |

## 本地构建与导出（Godot 4.7.2）

```powershell
# 同时导出 Windows 精简包与单线程 Web 包
.\tools\export_release.ps1 -GodotPath "C:\path\to\Godot_v4.7.2-stable_win64_console.exe"
```

## 许可与致谢
- 工程代码沿用 Godot Line 框架许可（见 [LICENSE](LICENSE)）；
- 曲目与字体授权信息见 [Levels/WorldExecuteMe/SOURCES.md](Levels/WorldExecuteMe/SOURCES.md) 与 [Levels/WorldExecuteMe/fonts/OFL-Noto.txt](Levels/WorldExecuteMe/fonts/OFL-Noto.txt)。
