# Glossary: Chinese (Simplified, zh-Hans)

Status: **machine, unreviewed** (D-02: the owner reviews zh before P9 exit).
Translation by Claude, written by hand per key (no external MT service).

## File and locale

* ARB file: `apps/taskflow/lib/l10n/app_zh.arb`, `@@locale` is `zh`. This is the
  name `tool/l10n_check.dart` (rule: `@@locale` equals the file name suffix) and
  `flutter gen-l10n` (class `AppLocalizationsZh`) both accept. A `zh_Hans` file
  would also generate, but the checker would need a script-aware name and
  `AppLocalizations.supportedLocales` would carry `zh_Hans`; plain `zh` is the
  simplest and is Simplified by construction (there is no `zh_Hant` ARB).
* `lib/src/l10n/locale_support.dart` needed no change: `selectableLocales()`
  treats an ARB without a script as covering the declared `zh-Hans` locale
  (`h.scriptCode == null`), and the selector shows 简体中文.
* Plurals: Chinese has one CLDR category. Every plural is `other{...}`; an
  explicit `=0{...}` is kept only where English reads differently for zero
  (`importWarningsCount`, `wellStreakValue`, `calDaySemantics`, ...). No `=1`,
  `one`, `two`, `few`, `many`.
* `@key` metadata is not repeated in `app_zh.arb` (placeholders and types come
  from the template, as for any non-template ARB).

## Style rules

* Mainland usage, concise, imperative for buttons, no "您" (the app speaks to
  "你").
* Full-width punctuation in Chinese text (，。：；？！（）), curly quotes
  “ ” for names and typed words, never ASCII quotes around Chinese.
* One space between a number or a placeholder and an adjacent Chinese
  word (`{count} 个任务`, `第 {n}/{total} 步`); none next to punctuation.
* Product name `TaskFlow`, keyboard keys (Ctrl, Cmd, Shift, Alt, Enter, Esc,
  Delete, Backspace, Home, End), file names, units KB/MB/GB, hex colours,
  IPs and amounts/formats are left untouched.
* Dates, times, numbers and money come from placeholders with `format`, so the
  Chinese shape (年月日, 24-hour or 上午/下午) is decided by `intl`, not by this
  file.

## Domain terms

Seeded from `src/lib/i18n.ts` of the old app (marked **old**), the rest chosen
for this ARB.

| English | 中文 | Note |
|---|---|---|
| TaskFlow | TaskFlow | **old** kept |
| Task / Tasks | 任务 | **old** |
| New task | 新任务 / 新建任务 | **old** (form titles use 新建) |
| Done / Completed | 已完成 | **old** |
| Pending | 待处理 | **old** |
| Not started | 未开始 | |
| In progress | 进行中 | |
| On hold | 搁置 | |
| Cancelled | 已取消 | |
| Focus | 专注 | **old** |
| Focus session | 专注时段 | |
| Habit | 习惯 | **old** |
| Streak | 连续天数 | prose may say 连续记录; short labels 连续天数 |
| Streak shield | 保护盾 | |
| Analytics | 分析 | **old** (not 数据分析) |
| Goal | 目标 | **old** |
| Key result | 关键结果 | OKR |
| Notes / Note | 笔记 | **old** |
| Projects | 项目 | **old** |
| Area | 领域 | |
| Tag | 标签 | |
| Category | 分类 | |
| Sprint | 冲刺 | **old** |
| Burndown | 燃尽图 | |
| Velocity | 速率 | |
| Story points | 故事点 | |
| Backlog | 待办池 (sprint), 待办积压 (weekly ritual) | |
| Achievements | 成就 | **old** |
| Settings | 设置 | **old** |
| Inbox | 收件箱 | |
| Today | 今天 | |
| Upcoming | 即将到来 | |
| Anytime | 随时 | |
| Someday | 将来 | the GTD parking list; "移到“将来”" |
| Overdue | 已逾期 | |
| Due date | 截止日期 | |
| Priority (very high ... very low) | 优先级 (最高 高 中 低 最低) | |
| Subtask | 子任务 | |
| Reminder | 提醒 | |
| Repeat / Recurring | 重复 | |
| Occurrence | 重复项 / 某一次 | |
| Calendar | 日历 | |
| Daily plan | 每日计划 | |
| Energy zones | 精力时段 | |
| Routine (daily) | 每日例程 / 例程 | |
| Ritual (morning, evening, weekly) | 仪式 (晨间 晚间 每周) | |
| Review (weekly) | 每周回顾 | |
| Reflection | 反思 | |
| Milestone | 里程碑 | |
| Roadmap / Timeline | 路线图 / 时间线 | |
| Critical path | 关键路径 | |
| Dependency | 依赖关系 | |
| Eisenhower matrix | 艾森豪威尔矩阵 | quadrants 立即做 / 计划安排 / 委派 / 舍弃 |
| Kanban board | 看板 | |
| Whiteboard | 白板 | |
| Mind map | 思维导图 | |
| Knowledge graph | 知识图谱 | |
| Template | 模板 | |
| Custom field | 自定义字段 | |
| People / Assignee | 人员 / 负责人 | |
| Wellness | 健康 | |
| Mood, Sleep, Gratitude, Water, Steps | 心情 睡眠 感恩 饮水 步数 | |
| Burnout risk | 倦怠风险 | |
| Finance | 财务 | |
| Account | 账户 | |
| Transaction | 交易 | |
| Transfer | 转账 | |
| Budget / Limit | 预算 / 限额 | |
| Savings goal | 储蓄目标 | |
| Debt | 债务 | |
| Net worth | 净资产 | |
| Opening balance | 期初余额 | |
| Reconcile | 对账 | |
| Void / Voided | 作废 / 已作废 | "Deleting voids it" = 删除即作废 |
| Reverse (refund) | 冲销（退款） | transfers/payments: 冲销（退回） |
| Correction | 更正 | |
| Receipt | 收据 | |
| Ledger | 账本 | (no ARB key uses the word; reserved) |
| Tombstone (deleted item kept for sync) | 已删除的项目 | user-facing wording only, never "墓碑" |
| paisa / minor units | untouched | amounts come from `TfLocaleFormat`, not from this file |
| Backup / Restore | 备份 / 恢复 | |
| Import / Export | 导入 / 导出 | |
| Sync | 同步 | |
| Pairing code | 配对码 | |
| Database health | 数据库健康 | |
| Student mode, GPA, Credits, Semester | 学生模式, 绩点, 学分, 学期 | |
| Level, XP, Season, Rank | 级, 经验值, 赛季, 段位 | |
| Strength, Intelligence, Discipline, Wisdom, Focus (D-04 spec names) | 力量 智力 自律 智慧 专注 | |
| Rarity (Common Rare Epic Legendary) | 普通 稀有 史诗 传说 | |
| Tier (Bronze Silver Gold Diamond) | 青铜 白银 黄金 钻石 (+ 铂金, 传奇 for ranks) | |
| Distraction blocker | 分心拦截 | |
| Binaural | 双耳节拍 | |
| Palette / command | 搜索和命令 | |
| Colours | 颜色 (not 色彩) | |

## Colour names

铜色 (copper), 蓝色, 绿色, 琥珀色, 紫色, 红色, 石板灰 (slate), 橄榄绿,
灰色, 藏青色 (navy).
