import '../models/interview_settings.dart';

/// A skill the generator can spot in a job ad, with a question about it.
class Skill {
  const Skill({
    required this.keywords,
    required this.labelHe,
    required this.labelEn,
    required this.questionHe,
    required this.questionEn,
  });

  /// Lower-case words that signal the skill. Latin words match as whole words;
  /// Hebrew words match anywhere, because Hebrew attaches prefixes (ב, ו, ל…).
  final List<String> keywords;
  final String labelHe;
  final String labelEn;
  final String questionHe;
  final String questionEn;

  String label(InterviewLanguage language) =>
      language == InterviewLanguage.he ? labelHe : labelEn;

  String question(InterviewLanguage language) =>
      language == InterviewLanguage.he ? questionHe : questionEn;
}

/// Fixed content used by the on-device question generator.
///
/// `{title}` is replaced with the job title: in Hebrew the bare title
/// ("לתפקיד מפתח/ת Flutter", or "לתפקיד הזה" when none was found), in English
/// a noun phrase ("the Flutter Developer role", or "this role").
abstract final class QuestionBank {
  static const String titlePlaceholder = '{title}';

  /// Words that suggest the text is a job ad at all.
  static const List<String> jobAdHints = [
    'דרוש',
    'משרה',
    'תפקיד',
    'ניסיון',
    'דרישות',
    'יתרון',
    'מועמד',
    'אחריות',
    'קורות חיים',
    'job',
    'position',
    'role',
    'experience',
    'requirements',
    'responsibilities',
    'candidate',
    'hiring',
    'skills',
  ];

  static const List<Skill> skills = [
    Skill(
      keywords: ['flutter'],
      labelHe: 'Flutter',
      labelEn: 'Flutter',
      questionHe: 'המשרה דורשת Flutter. תארו אפליקציה שבניתם ב-Flutter: איך בניתם את המסכים ואיך ניהלתם את ה-state?',
      questionEn: 'The role requires Flutter. Describe an app you built with Flutter: how did you structure the screens and manage state?',
    ),
    Skill(
      keywords: ['dart'],
      labelHe: 'Dart',
      labelEn: 'Dart',
      questionHe: 'מה ההבדל בין final ל-const ב-Dart, ואיך async ו-await עוזרים לשמור על ממשק שלא נתקע?',
      questionEn: 'What is the difference between final and const in Dart, and how do async and await keep the UI responsive?',
    ),
    Skill(
      keywords: ['react', 'react native'],
      labelHe: 'React',
      labelEn: 'React',
      questionHe:
          'ספרו על פרויקט שבניתם ב-React. איך חילקתם את הממשק לקומפוננטות?',
      questionEn: 'Tell me about a project you built with React. How did you split the UI into components?',
    ),
    Skill(
      keywords: ['javascript', 'typescript', 'js'],
      labelHe: 'JavaScript / TypeScript',
      labelEn: 'JavaScript / TypeScript',
      questionHe: 'איך אתם מטפלים בקוד אסינכרוני ב-JavaScript, ומה היתרון של TypeScript בפרויקט גדול?',
      questionEn: 'How do you handle asynchronous code in JavaScript, and what does TypeScript add in a large project?',
    ),
    Skill(
      keywords: ['python'],
      labelHe: 'Python',
      labelEn: 'Python',
      questionHe: 'ספרו על משימה שפתרתם ב-Python. אילו ספריות בחרתם ולמה?',
      questionEn: 'Tell me about a task you solved in Python. Which libraries did you choose, and why?',
    ),
    Skill(
      keywords: ['java', 'kotlin'],
      labelHe: 'Java / Kotlin',
      labelEn: 'Java / Kotlin',
      questionHe: 'תארו מערכת שכתבתם ב-Java או ב-Kotlin. איך דאגתם שהקוד יהיה קריא וניתן לתחזוקה?',
      questionEn: 'Describe a system you wrote in Java or Kotlin. How did you keep the code readable and maintainable?',
    ),
    Skill(
      keywords: ['c#', '.net'],
      labelHe: 'C# / .NET',
      labelEn: 'C# / .NET',
      questionHe: 'ספרו על פרויקט ב-C# או ב-.NET ועל אתגר טכני שפתרתם בו.',
      questionEn: 'Tell me about a C# or .NET project and a technical challenge you solved in it.',
    ),
    Skill(
      keywords: ['c++'],
      labelHe: 'C++',
      labelEn: 'C++',
      questionHe:
          'איך אתם מנהלים זיכרון ב-C++, ואילו טעויות נפוצות אתם נזהרים מהן?',
      questionEn: 'How do you manage memory in C++, and which common mistakes do you watch out for?',
    ),
    Skill(
      keywords: [
        'sql',
        'mysql',
        'postgresql',
        'מסד נתונים',
        'מסדי נתונים',
        'database',
      ],
      labelHe: 'SQL ומסדי נתונים',
      labelEn: 'SQL and databases',
      questionHe: 'תארו מסד נתונים שתכננתם. אילו טבלאות היו בו, ואיך שיפרתם שאילתה איטית?',
      questionEn: 'Describe a database you designed. What tables did it have, and how did you speed up a slow query?',
    ),
    Skill(
      keywords: ['git', 'github'],
      labelHe: 'Git',
      labelEn: 'Git',
      questionHe: 'איך אתם עובדים עם Git בצוות? ספרו על פעם שנאלצתם לפתור התנגשות (merge conflict).',
      questionEn: 'How do you use Git in a team? Tell me about a time you had to resolve a merge conflict.',
    ),
    Skill(
      keywords: ['aws', 'azure', 'gcp', 'cloud', 'ענן'],
      labelHe: 'שירותי ענן',
      labelEn: 'Cloud services',
      questionHe: 'באילו שירותי ענן השתמשתם, ואיך החלטתם מה להריץ בענן?',
      questionEn: 'Which cloud services have you used, and how did you decide what to run in the cloud?',
    ),
    Skill(
      keywords: ['docker', 'kubernetes', 'ci/cd', 'devops'],
      labelHe: 'DevOps ו-Docker',
      labelEn: 'DevOps and Docker',
      questionHe:
          'איך הייתם מעלים שירות חדש לסביבת ייצור בצורה בטוחה ואוטומטית?',
      questionEn: 'How would you ship a new service to production safely and automatically?',
    ),
    Skill(
      keywords: ['api', 'rest', 'backend', 'צד שרת'],
      labelHe: 'API וצד שרת',
      labelEn: 'APIs and backend',
      questionHe: 'תארו API שבניתם או שהתחברתם אליו. איך טיפלתם בשגיאות ובזמני תגובה ארוכים?',
      questionEn: 'Describe an API you built or integrated. How did you handle errors and slow responses?',
    ),
    Skill(
      keywords: ['qa', 'testing', 'בדיקות', 'אוטומציה', 'automation'],
      labelHe: 'בדיקות תוכנה',
      labelEn: 'Software testing',
      questionHe: 'איך אתם מחליטים מה לבדוק? תנו דוגמה לבאג שמצאתם לפני שהגיע למשתמשים.',
      questionEn: 'How do you decide what to test? Give an example of a bug you caught before it reached users.',
    ),
    Skill(
      keywords: [
        'machine learning',
        'ai',
        'למידת מכונה',
        'בינה מלאכותית',
        'llm',
      ],
      labelHe: 'AI ולמידת מכונה',
      labelEn: 'AI and machine learning',
      questionHe: 'ספרו על פרויקט שבו השתמשתם ב-AI או בלמידת מכונה. איך בדקתם שהתוצאות אמינות?',
      questionEn: 'Tell me about a project where you used AI or machine learning. How did you check the results were reliable?',
    ),
    Skill(
      keywords: [
        'data',
        'ניתוח נתונים',
        'analyst',
        'אנליסט',
        'tableau',
        'power bi',
      ],
      labelHe: 'ניתוח נתונים',
      labelEn: 'Data analysis',
      questionHe: 'תארו ניתוח נתונים שעשיתם. איזו שאלה הוא ענה עליה, ואיזו החלטה התקבלה בעקבותיו?',
      questionEn: 'Describe a data analysis you did. What question did it answer, and what decision followed?',
    ),
    Skill(
      keywords: ['excel', 'אקסל'],
      labelHe: 'Excel',
      labelEn: 'Excel',
      questionHe: 'מה הדבר המורכב ביותר שעשיתם ב-Excel? אילו נוסחאות או כלים שימשו אתכם?',
      questionEn: 'What is the most complex thing you have done in Excel? Which formulas or tools did you use?',
    ),
    Skill(
      keywords: ['שירות לקוחות', 'customer service', 'support', 'תמיכה'],
      labelHe: 'שירות לקוחות',
      labelEn: 'Customer service',
      questionHe: 'ספרו על לקוח כועס שטיפלתם בו. מה אמרתם, ואיך זה הסתיים?',
      questionEn: 'Tell me about an angry customer you handled. What did you say, and how did it end?',
    ),
    Skill(
      keywords: ['מכירות', 'sales'],
      labelHe: 'מכירות',
      labelEn: 'Sales',
      questionHe: 'ספרו על מכירה שהצלחתם לסגור למרות התנגדות של הלקוח.',
      questionEn:
          'Tell me about a sale you closed despite the customer pushing back.',
    ),
    Skill(
      keywords: [
        'ניהול',
        'management',
        'manager',
        'מנהל',
        'הובלה',
        'leadership',
      ],
      labelHe: 'ניהול והובלה',
      labelEn: 'Management and leadership',
      questionHe: 'תארו מקרה שבו הובלתם אנשים או פרויקט. איך חילקתם את העבודה ועקבתם אחרי ההתקדמות?',
      questionEn: 'Describe a time you led people or a project. How did you split the work and track progress?',
    ),
    Skill(
      keywords: [
        'עבודת צוות',
        'teamwork',
        'team player',
        'שיתוף פעולה',
        'collaboration',
      ],
      labelHe: 'עבודת צוות',
      labelEn: 'Teamwork',
      questionHe: 'ספרו על פרויקט צוותי. מה היה התפקיד שלכם, ואיך תרמתם להצלחה של הצוות?',
      questionEn: 'Tell me about a team project. What was your role, and how did you help the team succeed?',
    ),
    Skill(
      keywords: ['תקשורת', 'יחסי אנוש', 'communication', 'interpersonal'],
      labelHe: 'תקשורת בין-אישית',
      labelEn: 'Communication',
      questionHe:
          'תנו דוגמה לפעם שהייתם צריכים להסביר נושא מסובך למישהו שאינו מהתחום.',
      questionEn: 'Give an example of explaining a complicated topic to someone outside your field.',
    ),
    Skill(
      keywords: ['עצמאות', 'עצמאי', 'independent', 'self-motivated'],
      labelHe: 'עבודה עצמאית',
      labelEn: 'Working independently',
      questionHe:
          'ספרו על משימה שביצעתם לבד מההתחלה ועד הסוף. איך תכננתם אותה?',
      questionEn: 'Tell me about a task you did alone from start to finish. How did you plan it?',
    ),
    Skill(
      keywords: ['אנגלית', 'english'],
      labelHe: 'אנגלית',
      labelEn: 'English',
      questionHe: 'המשרה דורשת אנגלית. תארו בקצרה באנגלית פרויקט שעשיתם (Describe a project you worked on).',
      questionEn: 'Briefly describe, in English, a project you are proud of.',
    ),
  ];

  /// Requirement for years of experience, e.g. "לפחות 3 שנות ניסיון" / "3+ years".
  static String yearsLabel(int years, InterviewLanguage language) =>
      language == InterviewLanguage.he
      ? 'לפחות $years שנות ניסיון'
      : '$years+ years of experience';

  static String yearsQuestion(InterviewLanguage language) =>
      language == InterviewLanguage.he
      ? 'המשרה דורשת ניסיון קודם. איזה פרויקט מהשנים האחרונות מייצג אתכם הכי טוב, ולמה?'
      : 'The role asks for prior experience. Which project from recent years represents you best, and why?';

  /// Always the first question of general and mixed interviews.
  static String introQuestion(InterviewLanguage language) =>
      language == InterviewLanguage.he
      ? 'ספרו קצת על עצמכם ועל הדרך שהובילה אתכם להגיש מועמדות לתפקיד {title}.'
      : 'Tell me a little about yourself and what led you to apply for {title}.';

  static List<String> general(InterviewLanguage language) =>
      language == InterviewLanguage.he ? _generalHe : _generalEn;

  static List<String> professional(InterviewLanguage language) =>
      language == InterviewLanguage.he ? _professionalHe : _professionalEn;

  static const List<String> _generalHe = [
    'למה המשרה הזו מעניינת אתכם, ומה אתם יודעים על החברה שמציעה אותה?',
    'מהי החוזקה המקצועית הבולטת שלכם? תנו דוגמה מהניסיון שלכם.',
    'ספרו על נקודה שאתם עובדים לשפר, ומה אתם עושים בפועל כדי להשתפר בה.',
    'תארו מצב שבו הייתה לכם מחלוקת עם חבר צוות. מה עשיתם, ומה הייתה התוצאה?',
    'ספרו על כישלון או טעות שעשיתם. מה למדתם מזה?',
    'תארו משימה שעשיתם תחת לחץ זמנים. איך תכננתם וקבעתם סדרי עדיפויות?',
    'ספרו על הצלחה שאתם גאים בה במיוחד. מה היה החלק שלכם בה?',
    'איפה אתם רואים את עצמכם בעוד שלוש עד חמש שנים?',
    'למה כדאי לנו לבחור דווקא בכם לתפקיד {title}?',
    'ספרו על פעם שנדרשתם ללמוד משהו חדש מהר. איך ניגשתם לזה?',
  ];

  static const List<String> _generalEn = [
    'Why does this role interest you, and what do you know about the company offering it?',
    'What is your strongest professional quality? Give an example from your experience.',
    'Tell me about something you are working to improve, and what you actually do about it.',
    'Describe a disagreement with a teammate. What did you do, and what was the outcome?',
    'Tell me about a failure or a mistake you made. What did you learn from it?',
    'Describe a task you did under a tight deadline. How did you plan and prioritize?',
    'Tell me about a success you are especially proud of. What was your part in it?',
    'Where do you see yourself in three to five years?',
    'Why should we choose you for {title}?',
    'Tell me about a time you had to learn something new quickly. How did you approach it?',
  ];

  static const List<String> _professionalHe = [
    'מהן לדעתכם שלוש המשימות החשובות ביותר בתפקיד {title}, ואיך הייתם ניגשים לכל אחת?',
    'ספרו על הפרויקט המקצועי המשמעותי ביותר שעשיתם, ועל התפקיד שלכם בו.',
    'איך אתם מתעדכנים בתחום המקצועי שלכם?',
    'תארו בעיה מקצועית מורכבת שפתרתם. מה היו השלבים?',
    'מה הייתם עושים בחודש הראשון שלכם בתפקיד {title}?',
    'איך אתם בודקים שהעבודה שלכם איכותית לפני שאתם מגישים אותה?',
    'ספרו על משוב ביקורתי שקיבלתם על עבודה מקצועית. איך הגבתם?',
    'אילו כלים או שיטות עבודה עוזרים לכם להיות יעילים בתחום?',
  ];

  static const List<String> _professionalEn = [
    'What do you think are the three most important tasks in {title}, and how would you approach each?',
    'Tell me about the most significant professional project you have done, and your role in it.',
    'How do you keep up to date in your professional field?',
    'Describe a complex professional problem you solved. What were the steps?',
    'What would you do in your first month in {title}?',
    'How do you check that your work is of high quality before handing it in?',
    'Tell me about critical feedback you received on your work. How did you respond?',
    'Which tools or work methods help you be effective in this field?',
  ];
}
