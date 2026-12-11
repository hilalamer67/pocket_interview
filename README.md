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
| Sprint 01 | פיצ'רים 1–3 (ראו טבלה) | הושלם |

### חלוקת פיצ'רים – Sprint 01

| # | פיצ'ר | דרישות ב-PRD | מסכים | אחראי | PRD |
|---|---|---|---|---|---|
| 1 | הגדרת ראיון ויצירת שאלות | FR-2, FR-3, FR-4 | S3 → S4 | Hilal Adam | [F1](docs/features/F1-interview-setup.md) |
| 2 | מענה בהקלדה ומשוב לתשובה | FR-7, FR-8, FR-17 | S4, S5 | Hilal Adam | [F2](docs/features/F2-answer-feedback.md) |
| 3 | סיכום, שמירה והיסטוריה | FR-9, FR-10, FR-11, FR-14, FR-15 | S2, S6, S7, S8 | Hilal Adam | [F3](docs/features/F3-summary-history.md) |
| 4 | מענה בקול עם תמלול | FR-5, FR-6, NFR-5, NFR-6 | S4 | Hilal Adam | [F4](docs/features/F4-voice-answer.md) |

## הרצה

דרישות: [Flutter SDK](https://docs.flutter.dev/get-started/install) בגרסה 3.50 ומעלה (Dart 3.14), ו-Chrome או אמולטור Android.

```bash
git clone https://github.com/hilalamer67/pocket_interview.git
cd pocket_interview
flutter pub get
flutter run -d chrome      # או: flutter run  (אמולטור/טלפון מחובר)
```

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
│   ├── routes/app_routes.dart שמות ה-routes של המסכים
│   ├── theme/app_theme.dart   צבעים, טקסט וכפתורים (כפתור 48×48 לפחות)
│   └── utils/                 עיצוב תאריכים ומספרים
├── models/        ראיון, שאלה, תשובה, משוב, מצב ראיון, ראיון שהסתיים
├── services/      יצירת שאלות, ניתוח תשובות, בניית סיכום, שמירה על המכשיר, זיהוי דיבור
├── state/         HistoryStore: הראיונות השמורים, משותף לכל המסכים
├── screens/
│   ├── welcome/   S1 פתיחה
│   ├── shell/     ניווט תחתון: בית / היסטוריה / פרופיל
│   ├── home/      S2 בית
│   ├── setup/     S3 הגדרת ראיון
│   ├── interview/ S4 שאלה ותשובה
│   ├── feedback/  S5 משוב לתשובה
│   ├── summary/   S6 סיכום ראיון
│   ├── history/   S7 היסטוריה
│   └── profile/   S8 פרופיל והגדרות
└── widgets/       רכיבים משותפים
test/              בדיקות יחידה ו-widget
docs/              PRD ומסמכי פיצ'רים
```

> הערה: ב-Flutter 3.50 ה-widgets של Material מיובאים מ-`package:material_ui/material_ui.dart` (במקום `package:flutter/material.dart`).

## אבטחה

אין במאגר מפתחות API או סיסמאות. כל מה שנמצא ב-`lib/` מגיע לכל משתמש, ולכן מפתחות לשירותי AI יישמרו רק בצד השרת. קובצי `.env` חסומים ב-`.gitignore`.

## שימוש בכלי AI

כלי AI (Claude) שימש לסיוע בכתיבת קוד ותיעוד. כל הקוד נבדק, הורץ והותאם על ידי המפתח.
