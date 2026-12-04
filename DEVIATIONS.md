# DEVIATIONS.md — 巡检发现但未自动修改的事项

> 规则：涉及金额、权限、数据一致性、数据迁移、业务规则变更的问题只记录、不自动修改；
> 或经判断属刻意设计、改动收益低于风险的事项，留待人工决策。

## 2026-12-04 轮次 A（music）

1. **同步设置「忘记连接码 / 吊销设备」无确认弹窗**
   - 位置：`apps/pure_live/lib/modules/music/pages/music_settings_pane.dart`（musicSync 区，forgetKey 与 removeDevice 两处）
   - 现象：单击即断开配对/吊销凭证，之后需重新走连接流程。
   - 未自动修改的原因：属连接状态操作而非数据丢失，可随时重新配对恢复；加确认属交互偏好，
     且该区涉及同步服务的凭证生命周期（数据一致性敏感区），按规则记录待人工决策。

2. **播放条 `_BarProgress` 触控高度 20px（视觉 3px）**
   - 位置：`apps/pure_live/lib/modules/music/widgets/music_now_playing_bar.dart`（`_BarProgress`）
   - 现象：低于 desen_ui 44px 触控标准，但代码注释明示是刻意取舍（细线 seek 贴 bar 底缘，
     加高会侵入按钮行）；手机窄屏下它同时是唯一进度手势面。
   - 未自动修改的原因：源码注释表明为有意设计；若要改建议外扩透明手势区而非改变视觉高度，
     需实测手势不误触后再动。
