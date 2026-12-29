# CC Switch Multi · Windows x64

[下载最新安装包](https://github.com/reiasu2/cc-switch-multi/releases/latest) · [查看更新任务](https://github.com/reiasu2/cc-switch-multi/actions/workflows/multi-device.yml) · [上游项目](https://github.com/farion1231/cc-switch)

这是基于 CC Switch 官方稳定版维护的个人版本。在「用量统计」里打开「设备同步」，可以按设备、模型和小时查看用量。统计日期统一按北京时间划分。

## 从旧版升级

1. 退出正在运行的 CC Switch 和 CC Switch Multi，包括托盘中的实例。
2. 在本仓库的发布页下载以 `Windows-x64.msi` 结尾的安装包，运行安装程序。已经配对的设备可以继续使用原配置。
3. 从开始菜单打开 **CC Switch Multi**。如需确认更新地址，在「设置 → 关于」查看版本。

旧仓库的 4.0.60 及更早版本需要从这里手动升级一次。4.0.68 起，应用会检查本仓库的更新，安装由你确认。

## 版本和构建

源码保留上游版本号。为延续 Multi 原有的版本序列，Windows 安装包的补丁号在上游基础上加 4。例如，Multi 4.0.68 基于上游 4.0.64，支持数据库 v32。

发布流程每 8 小时检查一次官方稳定版。保留 Multi 的工作流和构建脚本，自动合并 Rust、TypeScript 和 Tauri 配置中互不重叠的相邻改动。双方改写同一行或在同一位置插入不同内容时，同步会在推送前停止，冲突文件列在 Actions 任务摘要里。

测试通过后才发布 MSI 和 SHA256SUMS.txt。历史版的 macOS 文件仅作存档。
