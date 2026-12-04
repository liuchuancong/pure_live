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

## 2026-12-04 轮次 C（multiview / room）

1. **multiview 墙玻璃底色常量与 OnVideoColors.paneGlass 并存且取值不同**
   - 位置：`apps/pure_live/lib/modules/live/multiview/multiview_wall.dart:4-5`
     （`_paneGlass = Color(0xAA0C1018)`、`_paneGlassEdge = Color(0x28FFFFFF)`）
   - 现象：`OnVideoColors.paneGlass = Color(0x99000000)` 注释明示同为"multi-view pane 玻璃底"，
     本文件另起两个本地字面量，alpha 与色相都不一致；同类用途的配色应一处决定。
   - 未自动修改的原因：两值视觉差异（更蓝、更不透明）可能是刻意调校，无法离线验证改用
     语义常量后的实际观感；待构建实测后人工决定统一方向（改本地值或上收进 OnVideoColors）。

2. **room_bottom_panel.dart 为无引用死代码**
   - 位置：`apps/pure_live/lib/modules/live/room/page/room_bottom_panel.dart`（全库 grep 无 import）
   - 现象：组件完整（拖拽把手 + 底部面板，glass card 形态），但当前无任何页面接线；
     其把手 grip 未居中的潜伏缺陷已就地修复。
   - 未自动修改的原因：接线（哪个宿主该用它）或删除属产品/架构决策，不属 UI 微修范围。
