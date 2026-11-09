# Arabic glossary (ar)

Status: machine, unreviewed (D-02). Seeded from the old app's
`src/lib/i18n.ts` (`TRANSLATIONS.ar`: Tasks, Focus, Habits, Analytics, Goals,
Notes, Projects, Sprints, Achievements, Settings, New Task, Completed, Pending,
greetings) and extended for the 5,968 keys of `apps/taskflow/lib/l10n/app_ar.arb`.
Modern Standard Arabic, everyday words, no regional slang.

## Rules

* Product name stays `TaskFlow` (Latin). The old `ur` seed transliterates it;
  `ar` and `es` kept it Latin, so do we.
* Amounts, currency codes, dates, times, units and placeholders are untouched.
  Numbers inside translated text are written with Western digits (the app's
  formatters decide on Arabic-Indic digits for values, P9-L4).
* Plural messages use all CLDR forms `one`, `two`, `few` (3 to 10), `many`
  (11 to 99) and `other` (100 and up, and the fallback for 0). An explicit `=0`
  branch is kept where English had one. English `=1{...}` became `one{...}`.
  Where the English message has no plural, the Arabic does not either, and the
  noun is put in a form that agrees with any number: "{count} من الأيام".
* Quotes are the Arabic guillemets for quoted UI names (the old
  "Someday" becomes «يومًا ما») and plain `"..."` around user-typed text and
  confirm words, as in English.
* Keyboard key names (Ctrl, Shift, Enter, Esc, Alt, Cmd, Delete, Home, End,
  Space, Backspace) stay Latin: they are printed on the keys.
* Parser tokens the user types stay Latin because capture parsing is
  English-first (D-15): `1h 30m`, `45m`, `p1` to `p5`, `+project`, `@tag`,
  `#category`, `~30m`, `Ctrl+N`, `Ctrl+K`, `https://`.
* File names in export dialogs are not translated (`receipts-{date}.zip`,
  `taskflow-{year}.png`, `mind-map.png`, `whiteboard.png`,
  `automation-log.csv`).
* Search keyword strings (`*Keywords*`) list Arabic words first and the English
  words after, so a person can find a setting typing either.

## Domain terms

| English | Arabic | Notes |
|---|---|---|
| task | مهمة (pl. مهام) | old app: مهمة |
| subtask | مهمة فرعية | |
| project | مشروع | old app: المشاريع |
| area (of life) | مجال | |
| tag | وسم (pl. وسوم) | |
| category | فئة | |
| priority | أولوية | Very high / High / Medium / Low / Very low = عالية جدًا / عالية / متوسطة / منخفضة / منخفضة جدًا |
| status | حالة | Not started / In progress / Pending / On hold / Completed / Cancelled = لم تبدأ / قيد التنفيذ / قيد الانتظار / معلّقة / مكتملة / ملغاة |
| due date | تاريخ الاستحقاق | overdue = متأخرة |
| Inbox | صندوق الوارد | |
| Today / Tomorrow / Someday | اليوم / غدًا / يومًا ما | "Someday" is a named bucket, quoted with « » |
| Upcoming / Anytime | القادمة / في أي وقت | |
| Calendar | التقويم | |
| Focus | التركيز | old app: التركيز |
| focus session / timer | جلسة تركيز / مؤقت | |
| break | استراحة | |
| Habit | عادة (pl. عادات) | old app: العادات |
| streak | سلسلة | "{n} days" streak = سلسلة {n} من الأيام |
| shield (streak shield) | درع | |
| challenge | تحدٍّ | |
| routine (daily checklist) | روتين | |
| ritual (morning, evening, weekly) | طقس (pl. طقوس) | kept apart from routine |
| weekly review | المراجعة الأسبوعية | |
| Wellness | العافية | old app: العادات والعافية |
| mood / sleep / gratitude | المزاج / النوم / الامتنان | |
| Goal | هدف (pl. أهداف) | old app: الأهداف |
| key result | نتيجة رئيسية | |
| milestone | معلم (pl. معالم) | |
| quarter | ربع | "Q1" = الربع الأول |
| Sprint | سبرنت | old app used السباقات (races); changed to the loanword, which is what Arabic-speaking teams say |
| burndown | مخطط الإنجاز التنازلي | |
| velocity | السرعة | |
| story points | نقاط القصة | |
| Roadmap / Gantt timeline | خارطة الطريق / الخط الزمني | |
| dependency / critical path | تبعية / المسار الحرج | |
| Notes | الملاحظات | old app: الملاحظات |
| note version / history | نسخة / سجل النسخ | |
| folder | مجلد | |
| Reading list | قائمة القراءة | |
| Template | قالب | |
| Whiteboard | السبّورة | |
| Mind map | خريطة ذهنية | |
| Knowledge graph | مخطط المعرفة | |
| Eisenhower matrix | مصفوفة أيزنهاور | quadrants named افعل الآن / جدول / فوّض / احذف |
| Analytics | التحليلات | old app: التحليلات |
| Achievements | الإنجازات | old app: الإنجازات |
| Settings | الإعدادات | old app: الإعدادات |
| Automations / rule / trigger | الأتمتة / قاعدة / محفّز | |
| Finance | المالية | |
| account | حساب | cash, bank account, card, digital wallet = نقد، حساب بنكي، بطاقة، محفظة رقمية |
| transaction | معاملة | expense / income / transfer = مصروف / دخل / تحويل |
| balance / net worth | رصيد / صافي الثروة | |
| budget / limit | ميزانية / حد | |
| savings goal | هدف ادخار | |
| debt / settled | دين (pl. ديون) / مسدَّد | borrowed = اقترضت, lent = أقرضت |
| receipt | إيصال | |
| reconcile | مطابقة (تسوية for the adjustment record) | |
| correction / void / reverse (refund) | تصحيح / إبطال (حذف مُبطل) / عكس (استرداد) | a "void" is the app's soft delete; the UI says "delete" and the history says مُبطلة |
| audit view | عرض التدقيق | |
| backup / restore / export / import | نسخ احتياطي / استعادة / تصدير / استيراد | |
| sync / pairing code / device | مزامنة / رمز الاقتران / جهاز | |
| Student mode, GPA, subject, assignment, exam | وضع الطالب، المعدل التراكمي، مادة، واجب، اختبار | |
| XP / level / season / badge / card / rank | نقاط خبرة / مستوى / موسم / شارة / بطاقة / رتبة | |
| 66-Day Reset | إعادة الضبط 66 يومًا | typed confirm word: «إعادة» |
| Distraction blocker | حاجب المشتتات | |
| Voice input | الإدخال الصوتي | |
| People / assignee | الأشخاص / مُسنَد إليه | |
| Quick capture | الإضافة السريعة | |
| Command palette | البحث والأوامر | |
| Dashboard widget | أداة | |
| Appearance / theme / accent / density | المظهر / السمة / اللون المميز / الكثافة | |
| Database health / compact | سلامة قاعدة البيانات / ضغط | |

## Greetings (old app, not in the ARB yet)

صباح الخير / مساء الخير / مساء النور (the old seed uses مساء النور for the
evening greeting; keep when a greeting key is added).

## Typed confirm words

The words a person must type are real Arabic words. The app compares what is
typed with the key, so a translator must change the key and its prompt together:

* `restoreConfirmWord` = «استعادة» (restore a backup); the prompt takes it as
  the `{word}` placeholder, so only this key changes.
* `rprogResetPhrase` = «إعادة» (reset the 66-day program); the prompt
  `rprogResetField` has the word written into the sentence, so both keys must
  carry the same word.
