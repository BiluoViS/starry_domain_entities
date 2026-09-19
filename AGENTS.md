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
`WorldbookEntry`(`Starry-Prompt-Compiler/lib/src/models/worldbook_entities.dart:120`)
字段高度重合(38 vs 43 个字段,30 个同名同类型),**但不要直接合并**:

- 本包那套是**编辑态**模型——服务于草稿、表单、增删改。
- compiler 那套是**运行时**模型——服务于匹配与装配。

差异不只是"多几个字段":有 5 处改名(`uid`↔`entryUid`、`order`↔`entryOrder` 等)、
3 处同名异型,以及 5 个只在运行时侧存在的字段。合并会让编辑态的中间状态污染
运行时契约。

真要收敛,先收敛**转换函数**和 `position` 的类型差异,而不是合并类。

### position 有四套互不等价的实现(数据正确性风险)

`position` 在链路上有三种表示(本包 `int`、compiler `String`、外部格式混用),
配套四套解析,**彼此行为不同**:

本包 `world_book_models.dart:11` 的私有 `_positionStringToNumber` 既不 `trim`
也不 `lowercase`,不认 `at_depth` / `outlet` / `antop` 等 8 个别名,
遇到不认识的值**一律静默落 0**;compiler 那套全都认。

后果有两个,都是真实的数据问题:

1. 同一本世界书经不同路径导入,**位置会变**。
2. `int 7 → toJson → fromJson` **不幂等**。

改这一带时,先把四套实现的行为对齐(尤其是别名表和未知值的处理),再谈合并。

### 数值 `id` 与字符串 `uid` 并存是经权衡的保留

世界书条目同时有数值 `id`(`:304`,可空可变)和字符串 `uid`(`:313`,非空 final)。
`id` 在当前 UUID 主干生产链上**永远是 null**,但在"导入 SillyTavern 数字 uid
世界书"这条路径上**会非 null**。

**这不是历史残渣。** `world_book_models.dart:296-303` 的文档注释与提交 `8b80406`
的正文都记录了:作者评估过删除它,**决定保留,理由是保住 JSON 往返契约** ——
外部格式里的数值 `id` 若不接住,往返就会丢信息。

要动它,需要先证明没有任何外部格式依赖数值 `id` 做条目引用,而不是把它当
遗留字段顺手删掉。

**一个真实缺陷**(与上面的保留决定无关):`json['id'] as int?` 是硬转型,
源文件里写 `"id": "5"`(字符串)会让整本书导入崩溃。这个值得修。

## 3. 验证

```powershell
dart analyze
dart test
dart format --set-exit-if-changed .
```

三条当前全绿(无 issue、39 用例全过、14 文件 0 changed；前提是本仓的 format 改动已提交)。
CI 不检查本包格式(详见 `Starry-Prompt-Compiler/AGENTS.md` 第 4 节),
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
