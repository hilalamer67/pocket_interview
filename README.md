# ראיון בכיס (PocketInterview)

אפליקציית מובייל ב-Flutter שמדמה ראיון עבודה מותאם למשרה. המשתמש מדביק מודעת דרושים, מקבל שאלות שנבנו ממנה, עונה עליהן, ומקבל משוב על כל תשובה: ציון, חוזקות, נקודות לשיפור ותשובה משופרת לדוגמה.

פרויקט בקורס **פיתוח אפליקציות מובייל חכמות עם AI**, מכללת כנרת, תשפ״ז.

- **מפתח:** Hilal Adam ([@hilalamer67](https://github.com/hilalamer67)) (פרויקט יחיד)
- **מסמך הדרישות המלא:** [docs/PRD-PocketInterview.pdf](docs/PRD-PocketInterview.pdf)
- **מסמכי PRD לפיצ'רים:** [docs/features/](docs/features/)

## מצב נוכחי

| ספרינט | מה נכלל | סטטוס |
|---|---|---|
| שלד | 8 המסכים (S1–S8), ניווט, ערכת עיצוב, עברית מימין לשמאל | ✅ |
| Sprint 01 | 8 פיצ'רים (F1–F8, ראו טבלה) | ✅ הושלם |
| AI | Gemini דרך שרת (Supabase Edge Function), המפתח בשרת בלבד | ✅ |
| טיפול בשגיאות | try-catch, מגבלות זמן והודעה שמסבירה את הסיבה לכל שגיאה | ✅ |
| בדיקות | 203 בדיקות אוטומטיות | ✅ עוברות |

### חלוקת פיצ'רים – Sprint 01

| # | פיצ'ר | דרישות ב-PRD | מסכים | אחראי | PRD |
|---|---|---|---|---|---|
| 1 | הגדרת ראיון ויצירת שאלות | FR-2, FR-3, FR-4 | S3 → S4 | Hilal Adam | [F1](docs/features/F1-interview-setup.md) |
| 2 | מענה בהקלדה ומשוב לתשובה | FR-7, FR-8, FR-17 | S4, S5 | Hilal Adam | [F2](docs/features/F2-answer-feedback.md) |
| 3 | סיכום, שמירה והיסטוריה | FR-9, FR-10, FR-11, FR-14, FR-15 | S2, S6, S7, S8 | Hilal Adam | [F3](docs/features/F3-summary-history.md) |
| 4 | מענה בקול עם תמלול | FR-5, FR-6, NFR-5, NFR-6 | S4 | Hilal Adam | [F4](docs/features/F4-voice-answer.md) |
| 5 | העלאת קורות חיים ושאלות מתוכם | FR-12 | S8, S3 | Hilal Adam | [F5](docs/features/F5-cv-upload.md) |
| 6 | הרשמה, התחברות ושמירה בחשבון | FR-1, FR-10, FR-11, NFR-3, NFR-4 | S1, S8 | Hilal Adam | [F6](docs/features/F6-auth-account.md) |
| 7 | מודל AI דרך שרת (Gemini), המפתח בשרת בלבד | FR-4, FR-7, NFR-3, NFR-10 | S3, S4, S5 | Hilal Adam | [F7](docs/features/F7-ai-server.md) |
| 8 | ממשק ניהול: מאגר שאלות, הודעה למשתמשים ונתוני שימוש | FR-19, NFR-4 | S9, S8, S2 | Hilal Adam | [F8](docs/features/F8-admin-content.md) |

## הרצה

דרישות: [Flutter SDK](https://docs.flutter.dev/get-started/install) בגרסה 3.50 ומעלה (Dart 3.14), ו-Chrome או אמולטור Android.

```bash
git clone https://github.com/hilalamer67/pocket_interview.git
cd pocket_interview
flutter pub get
flutter run -d chrome      # או: flutter run  (אמולטור/טלפון מחובר)
```

האפליקציה נבדקה ב-Chrome ובאנדרואיד (אמולטור Pixel 9). לבניית קובץ התקנה לאנדרואיד: `flutter build apk`. בנייה ל-iPhone דורשת מחשב Mac עם Xcode. בדיקה שרצה על המכשיר עצמו (למשל הקלדה בעברית בממשק הניהול): `flutter test integration_test -d <מכשיר>`.

בדיקות ואיכות קוד:

```bash
flutter analyze
flutter test
dart format lib test
```

## מבנה הקוד

```
lib/
├── main.dart                  נקודת הכניסה
├── app.dart                   MaterialApp: ערכת עיצוב, עברית RTL, routes
├── core/
│   ├── config/                כתובת Supabase והמפתח הציבורי
│   ├── routes/app_routes.dart שמות ה-routes של המסכים
│   ├── theme/app_theme.dart   צבעים, טקסט וכפתורים (כפתור 48×48 לפחות)
│   └── utils/                 עיצוב תאריכים ומספרים
├── models/        ראיון, שאלה, תשובה, משוב, מצב ראיון, ראיון שהסתיים
├── services/      יצירת שאלות, ניתוח תשובות, בניית סיכום, שמירה בחשבון ועל המכשיר, התחברות, זיהוי דיבור
├── state/         Session (מי מחובר) ו-HistoryStore (הראיונות), משותפים לכל המסכים
├── screens/
│   ├── welcome/   S1 פתיחה, התחברות והרשמה
│   ├── shell/     ניווט תחתון: בית / היסטוריה / פרופיל
│   ├── home/      S2 בית
│   ├── setup/     S3 הגדרת ראיון
│   ├── interview/ S4 שאלה ותשובה
│   ├── feedback/  S5 משוב לתשובה
│   ├── summary/   S6 סיכום ראיון
│   ├── history/   S7 היסטוריה
│   ├── profile/   S8 פרופיל והגדרות
│   └── admin/     S9 ממשק ניהול (למנהלי תוכן בלבד)
└── widgets/       רכיבים משותפים
test/              בדיקות יחידה ו-widget
docs/              PRD ומסמכי פיצ'רים
supabase/          השרת: טבלאות והרשאות (migrations), ופונקציית ה-AI (functions/ai)
```

> הערה: ב-Flutter 3.50 ה-widgets של Material מיובאים מ-`package:material_ui/material_ui.dart` (במקום `package:flutter/material.dart`).

## טיפול בשגיאות

- **Try-catch:** כל פנייה לשרת (התחברות, שמירה, מחיקה, AI) עטופה ב-`try-catch`, כך שתקלה לא מקריסה את האפליקציה.
- **Timeouts:** לכל פנייה לשרת יש מגבלת זמן של 15 שניות (ל-AI עד 30 שניות), כך שהאפליקציה לא "נתקעת" על מסך טעינה (`lib/core/utils/server_errors.dart`).
- **הודעות למשתמש:** כל שגיאה מסבירה מה נכשל, ממה זה נובע ומה לעשות, למשל: "המחיקה לא הצליחה: אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב." לכל בעיית רשת יש הסבר משלה: אין אינטרנט, השרת לא זמין, החיבור איטי, החיבור נקטע באמצע, כשל בחיבור המאובטח (SSL), ושרת מושהה. גם לכל קוד HTTP יש הסבר: 400, 401, 403, 404, 405, 408, 409, 413, 422, 429, 500, 502, 503, 504 ו-540, ולשגיאות של מסד הנתונים. הכול מוגדר ב-`lib/services/error_messages.dart`. בגרסת ה-Web הדפדפן לא מגלה אם אין אינטרנט או שהשרת כבוי, ולכן שם ההודעה מציינת את שתי האפשרויות. כשה-AI לא זמין, השאלות או המשוב נבנים במכשיר, והמשתמש רואה הודעה עם הסיבה.

צילומי מסך: `docs/screenshots/errors/`.

## אבטחה

אין במאגר מפתחות API או סיסמאות. כל מה שנמצא ב-`lib/` מגיע לכל משתמש, ולכן מפתחות לשירותי AI נשמרים רק בצד השרת, כ-secrets של Supabase. קובצי `.env` חסומים ב-`.gitignore`.

ב-`lib/core/config/supabase_config.dart` נמצאים רק כתובת הפרויקט והמפתח הציבורי (publishable). הם ציבוריים מטבעם: הגישה לנתונים מוגבלת בשרת בהרשאות ברמת שורה (RLS), כך שכל משתמש קורא וכותב רק את הראיונות שלו.

מי מנהל תוכן נקבע רק בשרת (טבלה `app_managers`, שאין אליה גישה מהאפליקציה). רק מנהל יכול לשנות את מאגר השאלות ואת ההודעה למשתמשים, והוא רואה סיכומי שימוש בלבד, לא נתונים של משתמשים. הוספת מנהל מתוארת ב-[F8](docs/features/F8-admin-content.md).

## שימוש בכלי AI

כלי AI (Claude) שימש לסיוע בכתיבת קוד ותיעוד. כל הקוד נבדק, הורץ והותאם על ידי המפתח.
