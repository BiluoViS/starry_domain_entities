<p align="center">
  <img src=".github/assets/starry-logo.png" alt="Starry 标志" width="120" height="120">
</p>
<h1 align="center">Starry Domain Entities</h1>
<p align="center"><a href="README.md">English</a> · <strong>简体中文</strong></p>

Starry 资产的 Dart 数据模型，覆盖角色、世界书、预设、Skill、合集和媒体引用。可在 Dart 或 Flutter 应用中使用同一套实体和 JSON 表示。

`AppMediaSource` 区分内容、服务端引用、外链、内置资源和本地输入。`MediaAssetAddress` 区分当前资产槽位和正式修订文件。存储、执行和访问资格由调用方负责。

Skill 支持独立与原生宿主装载清单、条件引用和绑定装载模式。宿主提供可信解锁条件，同一次选择约束提示词正文与工具可读文件。

世界书条目保留资格条件、带适用范围的投射身份和预算优先级。绑定可固定修订号及正文摘要；内容变化后，宿主须拒绝装载，直到作者明确选择新的修订。

角色草稿及详情投影分别保留群聊专用开场白和备用开场白。

## 快速开始

使用 Dart 3.9.2 或更新版本。克隆本仓库后运行 `dart pub get`。
本包没有运行时包依赖。

将本仓库添加为 Dart 项目的 Git 依赖，固定到已发布提交后，从以下入口导入：

```dart
import 'package:starry_domain_entities/starry_domain_entities.dart';
```

Character、Worldbook、完整 Persona、提示词块、正则与变量资产均在本包定义。
Dart 编译器和角色卡编解码直接依赖本包；本包不依赖引擎或格式适配。

先发布领域实体，再发布使用方。Git 分发必须固定到真实已发布提交，
未提交的本地工作树不能作为发布引用。

## 许可证

[Apache 2.0](LICENSE)
