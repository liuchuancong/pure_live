# PureLive 动效设计与工程标准（Motion Standard）

> 本文档是 PureLive 全局动效系统的落地标准。所有新功能、复杂页面、UI 重构和配置调整中的动画
> 必须遵循本文档；与 `AGENTS.md` 的产品级开发规则配合使用。

## 1. 使命

动效是产品设计的一部分，不是可选的视觉装饰。动效用于表达：

- 导航（页面从哪里来、回到哪里去）。
- 空间关系（推入是进入下一层，切换是平级替换）。
- 状态变化（悬停、选中、录制中、播放中）。
- 内容层级（场景级淡入 vs 控件级着色）。
- 加载进度（骨架屏、shimmer、spinner）。
- 播放状态（On Air 均衡器、录音呼吸、黑胶转动）。
- 系统反馈（Toast、确认弹窗、焦点环）。

## 2. 架构：令牌在 desen_ui 之上，不另起炉灶

动效令牌的唯一来源分两层：

1. **`DsMotion`（desen_ui）** — 双弹簧模型，主题管线端到端贯通
   （`DsTheme.motionOf(context)`）。Dialog、Panel、Toast、Popover、Tooltip、shimmer、
   spinner、按压缩放全部经它驱动。
   - tone 弹簧：颜色/透明度/阴影，200ms，无反弹。
   - move 弹簧：位置/尺寸/缩放，380ms·bounce 0.28；`moveDuration` 在 reduce-motion 下归零。
2. **应用层令牌（`shared/motion/pl_motion.dart`）** — desen_ui 未命名的时长词汇：
   - `PlDurations`：instant 100ms / quick 150ms / normal 200ms / emphasized 280ms /
     expressive 400ms（文档化的设计默认值，不是硬性上限）。
   - `PlCurves`：standard（easeOutCubic，进入）/ accelerate（easeInCubic，退出）/
     emphasized（easeInOut，循环与呼吸）。
   - `PlLoops`：onAirPulse 900ms / recordBreath 800ms / vinylSpin 24s。
   - `PlMotion.of(context)`：运行时解析门面，把上面三层与 reduce-motion 合并成一次读取。

**禁止**在页面里写裸的 `Duration(milliseconds: …)` / `Curves.xxx`。需要新时长时先问令牌层，
令牌层没有就先扩令牌层，而不是就地写数字。

## 3. 三条使用判则（按优先级）

1. **运动走弹簧，淡变走档位。**
   - 位置/尺寸/缩放 → `motion.move` + `motion.moveCurve`（velocity 保持用
     `moveSpringOrNull`）；reduce-motion 自动归零。
   - 颜色/透明度 → `motion.tone` + `motion.toneCurve`（悬停、选中、焦点）。
   - 内容交叉淡变 → `motion.crossfade`（280ms）+ `PlCurves`；场景级 → `motion.expressive`。
   - 退出/消失 → `motion.exitOf(...)`（主题的 exitFactor 0.7）。
2. **同一事件同一令牌。** 悬停永远是 tone；推入永远是共享轴；模块切换永远是 house crossfade。
   不允许同一语义在不同页面出现两套时长。
3. **reduce-motion 是行为，不是开关堆。** 平台"减少动画"在应用根部折叠进主题
   （`pure_live_app.dart` 的 DsTheme 覆盖层）→ `motion.reduced` → 移动类归零、循环静止化、
   页面转场只剩淡入。组件不要自己读 `MediaQuery.disableAnimationsOf`（例外：玻璃/对比度
   类视觉降级仍读原始信号）。

## 4. 页面导航语言

`DsApp` 基于 `WidgetsApp.router`（无 `pageTransitionsTheme` 钩子），页面转场统一由
`app/routing/motion/page_transitions.dart` 的 Page 工厂在 go_router 的 `pageBuilder`
交付：

| 场景 | Page | 语言 |
| --- | --- | --- |
| 推入详情页（房间、点播、专辑、设置分区…） | `PlSharedAxisPage`（typed 路由加 `PlSharedAxisRoute` mixin） | 新页沿阅读方向滑入 24px + 缩放 0.98→1 + tone 淡入；下层页 -16px 视差让位；pop 反向 |
| 工具页（导入、网页搜索） | `PlFadeThroughPage` | 淡入 + 0.96→1 落位，下层不动 |
| 必须不 remount 的路由（IPTV 换台） | `PlStaticPage` | 无过渡，稳定键 |
| 顶部导航/模块切换 | 壳层动画 | 分支切换：`PlActivationFade` 激活淡入；模块切换：`PlCrossfadeSwitcher` house crossfade（IPTV 模块除外——GlobalKey 复_parenting） |

- 弹簧曲线必须配弹簧 settle 时长（`moveCurve` 配 `moveDuration`），不能拿固定 280ms 驱动
  弹簧曲线（会中途跳变）。
- **TV：页面转场降级为纯淡入**（遥控导航不是空间手势）；D-pad 焦点动画维持
  `shared/focus/tv_focus_style.dart` 的既有调校（TV 专属令牌，不并入通用层）。
- 浮层（Dialog/Panel/Toast/Popover/Tooltip）已由 desen_ui 统一：不要用 `showDialog`/
  `showModalBottomSheet`/`showMenu`，走 `showAppDialog`/`app_panel`/`showDsToast`。

## 5. 交互反馈

- 按压缩放：`DsPressable` + `DsMotion.pressScale/pressScaleLarge`（由组件库承担，不自绘）。
- 焦点：`DsFocusRing`（键盘/遥控可见）。
- 悬停着色：tone 令牌。
- 触感：主题 `DsHaptics` 设置 + `DsHapticFeedback.play`。
- 拖动条、抽屉、面板档位（detents）：desen_ui 组件自带，勿重复实现。

## 6. 性能红线（不可协商）

1. **播放画面之上不做逐帧 BackdropFilter**——玻璃胶囊用预烘焙/廉价描边
   （`PlayerGlassPill` 先例）。
2. **不可见即暂停**：StatefulNavigationShell 的隐藏分支常驻内存，其中的循环动画
   必须以可见性为闸（TickerMode / paused 参数 / visibility provider）。悬停在
   IndexedStack 里的 `repeat()` 控制器是 bug。
3. **循环必须有名字、有归属**：新循环动画的周期进 `PlLoops`，控制器在 paused/reduced
   时 `stop()` 而不是空转。
4. **转场不阻塞输入**：页面推入动画期间新页已经可交互（不额外加输入闸）。
5. **弹簧配 settle 时长**（见 §4）。

## 7. 平台矩阵

| 能力 | 桌面 (Win/mac/Linux) | 手机/平板 | TV |
| --- | --- | --- | --- |
| 页面推入 | 共享轴滑入+淡入 | 同桌面（返回由系统手势承担） | 纯淡入 |
| 分支/模块切换 | 激活淡入 / house crossfade | 同 | 同 |
| 浮层 | desen_ui 弹簧语言（同一套） | 同（底部面板带 detents） | TV dialog 独立宿主 |
| 焦点动画 | DsFocusRing（仅键盘） | 无 | tv_focus_style（D-pad 调校） |
| reduce-motion | 平台设置 → 主题 → 全局 | 同 | 同 |

## 8. 验收清单（新动画 PR 必查）

- [ ] 时长/曲线来自令牌层，无裸数字。
- [ ] 语义映射正确：运动=move 弹簧，淡变=档位，悬停=tone，退出=exitOf。
- [ ] reduce-motion 下行为正确（移动消失、淡变保留、循环静止）。
- [ ] TV 上不引入空间滑动；焦点动画不回归。
- [ ] 循环动画有可见性闸；播放画面上无逐帧滤镜。
- [ ] 浅色/深色/自定义主题下视觉一致（动效令牌不随亮度变化，颜色类动画走主题色）。
