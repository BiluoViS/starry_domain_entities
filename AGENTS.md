# AGENTS.md — starry_domain_entities

Starry 的领域实体层。**纯 Dart,宿主无关**:无 Flutter、无 Riverpod、无 I/O、
无数据库。持有 preset / resource 实体、角色与世界书草稿、资产投影和可发布资产模型。

只依赖 `starry_prompt_compiler`——那里已经抽出了 Character / Worldbook 的运行时
类型,本包不重复定义它们。

## 1. 架构边界

- **只放数据形状与纯函数**。持久化、事务、ID 重映射、资产落盘都属于宿主用例,
  不进本包。
- **不引入 I/O 与平台依赖**:`dart:io`、`dart:ui`、`package:flutter` 一律禁止
  (当前 14 个 `.dart` 文件零命中,保持这个状态)。
- **运行时类型从 compiler 取**,不在本包另造一份。反向依赖(compiler 依赖本包)
  禁止,会形成环。

## 2. 两套世界书模型是有意为之

本包的 `WorldInfoEntryModel`(`world_book_models.dart:159`)与 compiler 的
`WorldbookEntry`(`starry_prompt_compiler/lib/src/models/worldbook_entities.dart:120`)
字段高度重合(38 vs 43 个字段,30 个同名同类型),**但不要直接合并**:

- 本包那套是**编辑态**模型——服务于草稿、表单、增删改。
- compiler 那套是**运行时**模型——服务于匹配与装配。

差异不只是"多几个字段":有 5 处改名(`uid`↔`entryUid`、`order`↔`entryOrder` 等)、
3 处同名异型,以及 5 个只在运行时侧存在的字段。合并会让编辑态的中间状态污染
运行时契约。

真要收敛,先收敛**转换函数**和跨包 `position` 类型一致性,而不是合并类。

### position 是 String 规范拼写(8 位置,拒绝而非静默)

`position` 在本包是 **String 规范拼写**,覆盖编译器全部 8 个 placement:
`before_char` / `after_char` / `before_example` / `after_example` /
`before_author_note` / `after_author_note` / `at_depth` / `outlet`。
入站适配器 `_positionToCanonical` 负责把外部拼写统一到规范形式,
出站 `toJson` 直接写字段(已是规范 String),保证**读入即写回**。

- 入站先 `trim` + `toLowerCase`,识别与 compiler `worldInfoPositionFromString`
  重叠的全部别名(含 `antop`/`anbottom`/`atdepth`/`emtop`/`embottom` 等)。
- ST 数字代码 0..7 也被接受,映射到规范拼写(官方 `world_info_position` enum):
  0=before_char, 1=after_char, 2=before_author_note, 3=after_author_note,
  4=at_depth, 5=before_example, 6=after_example, 7=outlet。
  来源: SillyTavern `public/scripts/world-info.js` release 分支 commit 37943ea4。
- 未知字符串、越界 int(8+/负数)、所有 `double`(含 `2.0`)、`bool`、`List`、`Map`
  一律抛 `InvalidWorldInfoPositionException`,不静默落 `before_char`。
- ST 导出时所有 8 个规范位置都有数字代码;仅未知位置字符串抛 `SillyTavernExportException`。
- `outletName` 是一等 String 字段(默认空串),position=outlet 时由 editor 填写,
  toJson 顶层写 `outlet_name`,compiler 经 `outputPolicy.outlet` 读取。
- 契约测试见 `test/position_round_trip_contract_test.dart`。

### 数值 `id` 与字符串 `uid` 并存是经权衡的保留

世界书条目同时有数值 `id`(`:304`,可空可变)和字符串 `uid`(`:313`,非空 final)。
`id` 在当前 UUID 主干生产链上**永远是 null**,但在"导入 SillyTavern 数字 uid
世界书"这条路径上**会非 null**。

**这不是历史残渣。** `world_book_models.dart:296-303` 的文档注释与提交 `8b80406`
的正文都记录了:作者评估过删除它,**决定保留,理由是保住 JSON 往返契约** ——
外部格式里的数值 `id` 若不接住,往返就会丢信息。

要动它,需要先证明没有任何外部格式依赖数值 `id` 做条目引用,而不是把它当
遗留字段顺手删掉。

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

三条当前全绿(无 issue、154 用例全过；前提是本仓的 format 改动已提交)。
CI 不检查本包格式(详见 `starry_prompt_compiler/AGENTS.md` 第 4 节),
提交前自己跑。

本包被 codec 与 injection_service 依赖,改公开类型后至少在这两个包跑一次
`dart analyze`,再回主工程验证。

## 4. 约定

- 不写墓碑注释,不为假想未来预埋兼容层。
- 改字段或序列化格式属于契约变更,要在交付说明里写清影响到哪些下游、
  旧数据还能不能读。
- 判断某个类型"没人用"时,注意它可能只被**文档注释引用为架构契约**
  (`PublishableAssetTypeDomainDescriptor` 就是这种),这类不等于死代码。
- 不在工作区根目录 `D:\Starry-1.07` 下创建任何文件,规则见根目录 `AGENTS.md`。
