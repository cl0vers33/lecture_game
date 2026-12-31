# 异能回响（URBAN ECHO）

手机上的双摇杆弹幕肉鸽，Flutter 课程期末项目。左半屏拖动移动，右半屏拖动射击，在五层随机地牢里清房间、捡道具、打 Boss；所有画面与音效都由代码实时生成，没有任何外部素材。

## 界面预览

| 战斗画面（手机截图） | 实机运行 |
| --- | --- |
| [![战斗画面](screenshots/game_combat.jpg)](screenshots/game_combat.jpg) | [![实机运行](screenshots/device.jpg)](screenshots/device.jpg) |

## 功能

* **双摇杆操作**：左半屏拖动移动，右半屏拖动瞄准射击；桌面端可用 WASD + 方向键
* **随机地牢**：以撒式房间网格，每层 9–11 间房，安全屋 / 战斗 / 商店 / 宝箱 / Boss，清空房间才会开门
* **五层递进**：Boss 依次为低频、镜面、熵、铁幕、回声母体；第 4、5 层会出现深层词条（护盾 / 迅捷 / 易爆 / 回复）
* **五名异能者**：疾风、铁壁、共振、夜刃、重奏，被动与初始道具各不相同
* **21 件道具**：金币商店与宝箱，加成可以叠加
* **回响吸收**：击杀掉落回响，最多携带 2 个，满槽触发一次共鸣爆发
* **异能超载**：击杀充能，满槽变身 6 秒，按角色差异化强化属性
* **监控摄像头**：可击毁的都市监控，视野锥被发现会引来增援
* **三档难度**：标准 / 困难 / 噩梦，影响敌人属性、数量与层间回复
* **三语言**：简体中文 / English / Kiswahili，运行时切换
* **图鉴 / 探索记录 / 设置**：敌人与道具图鉴、历史战绩、音效与震动开关

## 技术点

| 关注点  | 主要文件                          | 做法                                              |
| ---- | ----------------------------- | ----------------------------------------------- |
| 状态与循环 | `game/game_world.dart`        | 纯 Dart 的 `ChangeNotifier` 世界，`Ticker` 驱动，逻辑与界面分离，可单测 |
| 画面渲染  | `game/game_painter.dart`      | 一个 `CustomPainter` 画完整个房间：地牢、弹幕、角色、特效，全部代码生成  |
| 页面与路由 | `features/`                   | 启动页 → 主页 → 选角 → 战斗 → 结算，MaterialApp 路由       |
| 状态注入  | `app.dart`、`data/`            | `flutter_riverpod` 管理设置与战绩                      |
| 本地存储  | `core/settings.dart`、`data/repositories/record_repository.dart` | `shared_preferences` 保存设置与历史记录                   |
| 多语言   | `core/l10n.dart`              | 自建 `ValueNotifier` 文案控制器，三套字典                   |
| 音效    | `core/audio_manager.dart`     | `audioplayers` 播放 `tool/gen_audio.dart` 生成的 wav     |
| 手机适配  | `features/game/game_page.dart` | 锁定竖屏、战斗沉浸式全屏、HUD 与摇杆按屏幕短边缩放                     |

## 开发

```bash
flutter pub get
flutter test
flutter run -d <device-id>
```

打包安装到手机：

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

> Windows 上如果工程路径包含中文，Flutter 的 AOT 快照会报 `Unable to read file ... app.dill`。把工程放到纯英文路径（或建一个英文目录联接）再构建即可。

## 目录结构

```
lib/
├── main.dart                 入口：锁定竖屏、系统栏样式
├── app.dart                  MaterialApp 与主题、多语言作用域
├── core/
│   ├── audio_manager.dart    音效播放
│   ├── haptic.dart           震动
│   ├── l10n.dart             中文 / English / Kiswahili 文案
│   ├── settings.dart         音效、震动等设置持久化
│   └── theme.dart            配色与字体
├── data/repositories/
│   └── record_repository.dart  战绩存储
├── features/
│   ├── home/                 启动页与主页
│   ├── select/               选择异能者与难度
│   ├── game/                 战斗页：摇杆、HUD、暂停
│   ├── result/               结算页
│   ├── codex/                图鉴
│   ├── records/              探索记录
│   └── settings/             设置
├── game/
│   ├── game_world.dart       一局的全部状态与规则
│   ├── game_painter.dart     整个房间的绘制
│   ├── dungeon.dart          地牢生成
│   ├── entities.dart         玩家、敌人、子弹、拾取物
│   ├── agent_defs.dart       异能者数值
│   ├── enemy_defs.dart       敌人与 Boss 数值
│   ├── item_defs.dart        道具数值
│   ├── difficulty.dart       三档难度
│   ├── run_result.dart       结算数据
│   ├── input_state.dart      输入状态
│   └── math_utils.dart       向量与插值工具
└── widgets/                  漫画分镜风组件、背景、扫描线、立绘、图标

test/
├── game_logic_test.dart      地牢生成、道具、超载、回响、战斗、Boss
└── result_page_test.dart     结算页在手机宽度下的渲染
```

## 测试

```bash
flutter test
```

覆盖地牢生成（房间数、连通性、种子可复现）、道具叠加、低血量加成、异能超载、深层词条、回响共鸣、射击击杀、受击无敌、Boss 弹幕与传送门，以及结算页的渲染。

## 说明

纯单机，不联网，不收集任何数据；设置与战绩只存在手机本地。

画面与音效全部由代码生成，角色、敌人与剧情均属虚构，无版权素材。

[MIT License](LICENSE)
