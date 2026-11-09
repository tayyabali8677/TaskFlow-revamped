# Urdu glossary (P9-T03a)

Status: **machine, unreviewed** (D-02). Native-speaker review by the owner is a
blocker for "done". Terms below are the choices made in `app_ur.arb`; change a
term by search and replace in the ARB, then run `dart tool/l10n_check.dart`.

Style: everyday Urdu, simple words, Naskh script (D-14, Noto Naskh Arabic).
Numbers in messages stay ASCII digits (`{count}`, `1`, `100`); the digit shape is
decided by `TfLocaleFormat` where a formatter is used, not by the ARB.
Punctuation is Urdu (`،` `۔` `؟`). The product name `TaskFlow` stays in Latin
letters. Keys, placeholders, ICU structure, file names, amounts and currency
formats are untouched.

Seeded from the old web app (`src/lib/i18n.ts`, `TRANSLATIONS.ur`): task کام,
focus توجہ, habits عادات, analytics تجزیہ, goals اہداف, notes نوٹس, projects
منصوبے, settings ترتیبات, sprints اسپرنٹ (kept as the loan word), done / completed
مکمل, pending زیر التوا. Greetings are not in the ARB. The old app wrote the
product name in Urdu letters (ٹاسک فلو); the brief says keep `TaskFlow`.

## Core terms

| English | Urdu | Notes |
|---|---|---|
| Task | کام | old app. Plural identical (`{count} کام`) |
| Subtask | ذیلی کام | |
| Project | منصوبہ / منصوبے | |
| Area | شعبہ / شعبے | life area, not a place |
| Tag | ٹیگ | loan word |
| Inbox | ان باکس | loan word |
| Today | آج | |
| Tomorrow | کل | "کل" is also "yesterday"; yesterday is گزشتہ کل |
| Overdue | تاخیر شدہ | |
| Due date | مقررہ تاریخ | chips use مقررہ |
| Upcoming | آنے والے | |
| Anytime | کسی بھی وقت | |
| Someday | کسی دن | **low confidence**, see review |
| Priority | ترجیح | levels: بہت زیادہ, زیادہ, درمیانی, کم, بہت کم |
| Status | حالت | Not started شروع نہیں ہوا, In progress جاری, Pending زیر التوا, On hold روکا ہوا, Completed مکمل, Cancelled منسوخ |
| Estimate | اندازہ | |
| Reminder | یاد دہانی | |
| Repeat / recurring | دہرانا / دہرایا جانے والا کام | one occurrence is "بار" or "دن" by context |
| Pin | پن کریں | |
| Archive | آرکائیو | |
| Duplicate (verb) | نقل بنائیں | |
| Merge (tags) | ضم کریں | |
| Undo | واپس کریں | |
| Quick capture | فوری اندراج | |
| Calendar | کیلنڈر | |
| Daily plan | روزانہ منصوبہ | |
| Energy zones | توانائی کے اوقات | |
| Board / table / list view | بورڈ / جدول / فہرست | |
| Timeline / Roadmap | ٹائم لائن / روڈ میپ | |
| Dependency | انحصار | critical path = نازک راستہ |
| Burndown / velocity | برن ڈاؤن / رفتار | |
| Milestone | سنگ میل | |
| Template | سانچہ | |

## Focus, habits, wellness

| English | Urdu |
|---|---|
| Focus session | توجہ کا سیشن |
| Break (short / long) | مختصر / لمبا وقفہ |
| Habit | عادت |
| Streak | سلسلہ (e.g. "5 دن کا سلسلہ") |
| Shield (streak) | ڈھال |
| Skip (habit day) | ناغہ |
| Missed | رہ گیا / چھوٹ گیا |
| Challenge | چیلنج |
| Routine | معمول |
| Ritual (morning / evening / weekly) | معمول (صبح / شام / ہفتہ وار) |
| Wellness | صحت و تندرستی |
| Mood | مزاج (Awful بہت برا, Bad برا, Okay ٹھیک ٹھاک, Good اچھا, Great بہت اچھا) |
| Sleep, Gratitude, Water, Steps | نیند, شکرگزاری, پانی, قدم |
| Burnout risk | تھکن کا خطرہ |
| Goal / key result | ہدف / کلیدی نتیجہ |
| Weekly review | ہفتہ وار جائزہ |

## Finance

Amounts, currency symbols and formats come from placeholders and are not
translated. "Paisa" never appears as a word in the ARB.

| English | Urdu | Notes |
|---|---|---|
| Account | اکاؤنٹ | |
| Transaction | لین دین | singular and plural identical |
| Expense / Income | خرچ / آمدنی | |
| Transfer | منتقلی | |
| Balance | بیلنس | |
| Net worth | خالص مالیت | |
| Budget / limit | بجٹ / حد | |
| Savings goal | بچت کا ہدف | |
| Debt | قرض | "I lent" میں نے قرض دیا, "I borrowed" میں نے قرض لیا |
| Owed to you / You owe | آپ کے واجبات وصول طلب / آپ پر واجب الادا | |
| Receipt | رسید | |
| Reconcile | حساب ملائیں | |
| Void (a record) | کالعدم کرنا | shown with "حذف" in user wording |
| Reverse / refund | واپسی (refund), الٹائیں (bounce / reversal) | **low confidence** |
| Correction | درستی | |
| Audit view | آڈٹ منظر | |

## App, data, system

| English | Urdu |
|---|---|
| Backup / Restore | بیک اپ / بحال کریں |
| Import / Export | امپورٹ / ایکسپورٹ (loan words, used as in apps) |
| Sync | ہم آہنگی |
| Pairing code | جوڑنے کا کوڈ |
| Device | آلہ |
| Notification | اطلاع / اطلاعات |
| Quiet hours | خاموش اوقات |
| Database health | ڈیٹا بیس کی صحت |
| Appearance / Theme / Density | ظاہری شکل / تھیم / کثافت |
| Modules | ماڈیول |
| Automation / rule / trigger / action | آٹومیشن / اصول / محرک / عمل |
| Custom field | حسب ضرورت خانہ |
| Whiteboard / Mind map / Knowledge graph | وائٹ بورڈ / مائنڈ میپ / علمی گراف |
| Analytics | تجزیہ |
| Student mode | طالب علم موڈ |
| Distraction blocker | توجہ بھٹکانے والی چیزوں کا بلاکر |
| Progress (RPG) | پیش رفت; Level لیول; XP kept as `XP`; Season سیزن; Badge بیج; Card کارڈ; Hard mode سخت موڈ; Combo کومبو |
| Rarity | عام, نایاب, ایپک, افسانوی |
| Tiers | کانسی, چاندی, سونا, ہیرا; Platinum پلاٹینم |

## Kept in Latin on purpose

`TaskFlow`, `Ctrl`, `Cmd`, `Shift`, `Alt`, `Enter`, `Esc`, `Delete`, `Backspace`,
`Home`, `End`, `Space`, `JSON`, `PDF`, `GPA`, `XP`, `KB`/`MB`/`GB`, `Hz`,
file names (`receipts-{date}.zip`, `whiteboard.png`, ...), the quick-capture
syntax examples (`tomorrow at 4pm`, `p1`, `+project`, `@tag`, `#category`,
`~30m`, `every weekday`, because the parser is English-first, D-15), estimate
examples (`45m`, `1h 30m`, because that is what the parser reads), the
confirmation words `restore` and `reset` (so they can be typed on any
keyboard), `https://`, `Merge` / `Replace` (labels in the old English web app),
and `Syncthing`, `OneDrive`.

## Search keyword lists

`shubKeywords*`, `kbdKeywords`, `helpKeywords`, `dbhKeywords`, `aboutKeywords`,
`cateditKeywords`, `cfieldKeywords`, `peopleKeywords` are matched as search
terms. Each has the Urdu words followed by the English ones, so a person with an
English keyboard still finds the screen.

## Plurals

Urdu has `one` and `other` (CLDR). Counts read `{count} کام` in both, so most
branches differ only where a word changes (`1 رسید` / `3 رسیدیں`). English
`=1{...}` branches became `one{...}` because the checker requires `one` for Urdu;
`=0{...}` is kept where English has it.
