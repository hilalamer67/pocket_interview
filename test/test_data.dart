/// Sample texts shared by the tests.
abstract final class TestData {
  static const flutterAdHe =
      '''דרוש/ה מפתח/ת Flutter לחברת סטארטאפ בתחום הבריאות
תיאור התפקיד: פיתוח אפליקציית מובייל לאנדרואיד ול-iOS, עבודה צמודה עם צוות המוצר והעיצוב.
דרישות:
- 2+ שנות ניסיון בפיתוח מובייל
- ניסיון ב-Flutter וב-Dart
- היכרות עם REST API ו-Git
- יכולת עבודה בצוות ואנגלית ברמה טובה
יתרון: ניסיון עם Firebase''';

  static const serviceAdEn = '''Customer Service Representative
We are looking for a friendly candidate to join our support team.
Requirements: excellent communication skills, experience with Excel,
fluent English. Responsibilities include answering customer calls.''';

  /// Long enough to pass the length check, but not a job ad.
  static const recipe =
      'מתכון לעוגת שוקולד: מערבבים שתי כוסות קמח, כוס סוכר, שלוש ביצים '
      'ומאה גרם שוקולד מומס, ואופים חצי שעה בתנור חם.';

  /// A full STAR answer with an example and a number.
  static const goodAnswerHe =
      'בפרויקט הגמר שלי בקורס פיתוח מובייל, הייתי צריכה לבנות אפליקציית Flutter לניהול תורים. '
      'המשימה שלי הייתה לבנות את המסכים ואת ניהול ה-state. '
      'החלטתי להשתמש ב-Provider, ובניתי את המסכים בצורה מודולרית. '
      'לאחר מכן כתבתי בדיקות widget לכל מסך. '
      'בסוף הצלחנו להגיש בזמן, והמרצה נתן לנו ציון 95.';

  /// Short, full of filler words, no structure.
  static const fillerAnswerHe =
      'כאילו אני בעצם יודעת Flutter כזה טוב, כאילו עשיתי כמה דברים בעצם';

  /// Has nothing to do with the question.
  static const offTopicHe =
      'אני אוהבת לבשל ולטייל בטבע בסופי שבוע עם המשפחה שלי';

  static const goodAnswerEn =
      'In my last job at a call center, my task was to reduce complaints. '
      'I decided to build a short script for difficult calls, and I trained '
      'three new colleagues to use it. As a result, complaints dropped by 20% '
      'in two months.';
}
