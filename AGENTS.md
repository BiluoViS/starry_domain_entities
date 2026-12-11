# AGENTS.md — starry_domain_entities

Starry 的领域实体层。**纯 Dart,宿主无关**:无 Flutter、无 Riverpod、无 I/O、
无数据库。持有 preset / resource 实体、角色与世界书草稿、资产投影和可发布资产模型。

本包是公共资产模型底层，不依赖 `starry_prompt_compiler` 或任何兄弟仓。
Character、Worldbook、完整 Persona、提示配置、正则与变量资产在本包定义；
编译器与编解码均直接依赖本包。

## 1. 架构边界

- **只放数据形状与纯函数**。持久化、事务、ID 重映射、资产落盘都属于宿主用例,
  不进本包。
- **不引入 I/O 与平台依赖**:`dart:io`、`dart:ui`、`package:flutter` 一律禁止
  不得将宿主 API 引入公共资产模型。
- **只有一份公共资产类型**。编译器的匹配结果、执行单元、候选和预算结果
  不进入本包；禁用配置与 Lore 元数据不引用执行类型。

## 2. 两套世界书模型是有意为之

本包的 `WorldInfoEntryModel`(`world_book_models.dart`)与
`WorldbookEntry`(`lib/src/worldbook_entities.dart`)
字段高度重合(38 vs 43 个字段,30 个同名同类型),**但不要直接合并**:

- 本包那套是**编辑态**模型——服务于草稿、表单、增删改。
- WorldbookEntry 是**规范保存资产**；编译器按它生成执行输入。

差异不只是"多几个字段":有 5 处改名(`uid`↔`entryUid`、`order`↔`entryOrder` 等)、
3 处同名异型,以及 5 个只在运行时侧存在的字段。合并会让编辑态的中间状态污染
运行时契约。

真要收敛,先收敛**转换函数**和跨包 `position` 类型一致性,而不是合并类。

### position 是 String 规范拼写(8 位置,拒绝而非静默)

`position` 在本包是 **String 规范拼写**,覆盖编译器全部 8 个 placement:
`before_char` / `after_char` / `before_example` / `after_example` /
`before_author_note` / `after_author_note` / `at_depth` / `outlet`。
`canonicalWorldInfoPosition` 是规范位置的唯一读取器；缺省为 `before_char`，
显式值只接受八种精确拼写。别名、数字、大小写或空白变体在规范读取时拒绝，
不静默落 `before_char`。

- ST 数字 0..7、历史别名与空白大小写归一化只在 codec 的外部文件边界执行。
- `.starry` 规范正文直接读入，不再执行 ST 顺序或位置转换。
- `outletName` 是一等 String 字段(默认空串),position=outlet 时由 editor 填写,
  toJson 顶层写 `outlet_name`,compiler 经 `outputPolicy.outlet` 读取。
- 契约测试见 `test/position_round_trip_contract_test.dart`。

`Worldbook.fromJson`、`WorldbookEntry.fromJson`、`Character.fromJson` 是规范
正文读取器；宿主显式提供身份和缺省时间。它们不生成 UUID、不读取当前时间。
存储宿主可显式提供 `entryUid`，保全历史空 `entry_uid`；
规范文件未提供该宿主身份时，仍要求正文包含非空 `uid`。
`worldbook_conversion.dart` 统一编辑草稿与规范资产转换，应用适配仅负责
目录行 ID 和持久状态。数值 ID、vectorized 原始形状和 outlet 在既有
`st_extra` 中往返，未识别的 extra 键保留；资格或投影的有效性由各自模型校验。

### 数值 `id` 与字符串 `uid` 并存是经权衡的保留

世界书条目同时有数值 `id`(`:304`,可空可变)和字符串 `uid`(`:313`,非空 final)。
`id` 在当前 UUID 主干生产链上**永远是 null**,但在"导入 SillyTavern 数字 uid
世界书"这条路径上**会非 null**。

**这不是历史残渣。** `world_book_models.dart:296-303` 的文档注释与提交 `8b80406`
的正文都记录了:作者评估过删除它,**决定保留,理由是保住 JSON 往返契约** ——
外部格式里的数值 `id` 若不接住,往返就会丢信息。

要动 `id`,需要先证明没有任何外部格式依赖数值 `id` 做条目引用。
`uid` 单独解析:真实数字 `5` 与 `5.0` 规范成同一个字符串 `"5"`,分数不取整；
字符串 `"05"`、`"5.0"` 等不按数值解释。

### `id` 入站形状已收紧为解析契约(拒绝而非硬转型)

原来的 `json['id'] as int?` 是硬转型:源文件写 `"id": "5"`(SillyTavern 数字
uid 世界书的常见形状)会抛 `type 'String' is not a subtype of type 'int?'`,
整本书导入崩溃。现在走 `_coerceWorldInfoId`(`world_book_models.dart`):

- 缺省 / `null` -> `id` 保持 null;
- `int` -> 原样接收;
- 整数值 `double`(序列化器写成 `5.0`)-> 转成它的 int,保留数值 id 语义;
- 纯十进制整数字符串(trim 后,可选前导 `-`)-> `int.tryParse` 安全解析为 int,
  `"5"` 读入即数值 `5`,`toJson` 仍写成 JSON 数字 `5`。

其他形状一律抛 `InvalidWorldInfoIdException`(字段 `id` + 到达值的运行时类型
+ 简短无值原因),不静默落 0:非整数 / 非有限 `double`(`1.7`、NaN、
Infinity)、`bool`、`List`、`Map`、非十进制字符串(`"5.0"`、`"1e3"`、
`"abc"`、空串、`"+5"`、全角数字)、以及超出 Dart 64 位 int 范围的值。
异常只报字段与安全值类型,不回显原始内容(条目载荷可能很大或敏感)。

注意它比 `position` 策略**宽松**:position 拒绝所有 double(含 `2.0`),而
id 接受整数值 double——因为本字段的意义就是把外部数值 id 接住并往返保留。
契约测试见 `test/world_info_entry_id_contract_test.dart`。

## 3. 验证

```powershell
dart analyze
dart test
dart format --set-exit-if-changed .
```

验证以当前命令结果为准。GitHub Actions 已停用；本地完成格式检查。

本包被 codec 与 injection_service 依赖,改公开类型后至少在这两个包跑一次
`dart analyze`,再回主工程验证。

## 4. 约定

- 不写墓碑注释,不为假想未来预埋兼容层。
- 改字段或序列化格式属于契约变更,要在交付说明里写清影响到哪些下游、
  旧数据还能不能读。
- 判断某个类型"没人用"时,注意它可能只被**文档注释引用为架构契约**
  (`PublishableAssetTypeDomainDescriptor` 就是这种),这类不等于死代码。
- 临时产物放系统临时目录，正式交付遵守工作区 `AGENTS.md`。
