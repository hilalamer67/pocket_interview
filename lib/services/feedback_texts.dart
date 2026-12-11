import '../models/interview_settings.dart';

/// The four parts of a STAR answer.
enum StarPart { situation, task, action, result }

/// Marker words and feedback wording for one language, used by
/// [LocalAnswerAnalyzer]. Hebrew markers match inside words (Hebrew attaches
/// prefixes); Latin markers match whole words.
abstract class FeedbackTexts {
  const FeedbackTexts();

  static FeedbackTexts of(InterviewLanguage language) =>
      language == InterviewLanguage.he
      ? const HebrewFeedbackTexts()
      : const EnglishFeedbackTexts();

  // ---- word lists ----
  List<String> get fillers;
  List<String> get stopwords;
  Map<StarPart, List<String>> get starMarkers;
  List<String> get exampleMarkers;
  List<String> get connectors;

  /// The start of the intro question ("tell me about yourself"), which gets a
  /// present / past / future answer template instead of STAR.
  String get introPrefix;

  // ---- improved answer ----
  Map<StarPart, String> get starLabels;
  Map<StarPart, String> get starPlaceholders;
  List<String> get introLabels;
  List<String> get introPlaceholders;

  // ---- strengths ----
  String contentWithExample();
  String contentRelevant(String word);
  String contentWeak();
  String structureStrong(List<StarPart> found);
  String structureWeak();
  String clarityStrong();
  String clarityWeak();
  String languageClean();
  String languageFewFillers();
  String languageWeak();

  // ---- improvements ----
  String offTopic();
  String noExample();
  String tooShort();
  String tooLong();
  String linkRequirement(String requirement);
  String closeWithJobLink();
  String missingStarParts(List<StarPart> missing);
  String measurableResult();
  String moreOnActions();
  String longSentences();
  String choppySentences();
  String useConnectors();
  String openWithSummary();
  String removeFillers(List<String> found);
  String avoidRepeating(String word);
  String useJobTerms(String requirement);
  String readAloud();

  /// Disclaimer under every feedback (F2-10).
  // Interview summary (feature 3): fill-ins from the criteria averages.

  /// Content, structure, clarity, language – in that order.
  List<String> get criterionNames;
  String strongCriterion(String name, double average);
  String weakCriterion(String name, double average);

  String get disclaimer;

  String partNames(List<StarPart> parts) =>
      parts.map((p) => starLabels[p]!).join(', ');
}

class HebrewFeedbackTexts extends FeedbackTexts {
  const HebrewFeedbackTexts();

  @override
  List<String> get fillers => const [
    'כאילו',
    'אממ',
    'אמ',
    'אה',
    'אהה',
    'בעצם',
    'כזה',
    'כזאת',
    'יעני',
    'נגיד',
    'סתם',
  ];

  @override
  List<String> get stopwords => const [
    'של',
    'את',
    'על',
    'עם',
    'אני',
    'אתם',
    'אתה',
    'זה',
    'זו',
    'זאת',
    'גם',
    'כל',
    'לא',
    'כן',
    'היה',
    'היתה',
    'הייתה',
    'אבל',
    'או',
    'אם',
    'כי',
    'מה',
    'איך',
    'למה',
    'אשר',
    'שלי',
    'שלכם',
    'אותו',
    'אותה',
    'הם',
    'הוא',
    'היא',
    'אנחנו',
    'יש',
    'אין',
    'רק',
    'עוד',
    'מאוד',
    'ספרו',
    'תארו',
    'תנו',
    'אתכם',
    'לכם',
    'בה',
    'בו',
    'שם',
    'כך',
    'אחד',
    'אחת',
  ];

  @override
  Map<StarPart, List<String>> get starMarkers => const {
    StarPart.situation: [
      'כשהייתי',
      'כשעבדתי',
      'כשלמדתי',
      'כשהתחלתי',
      'בפרויקט',
      'בעבודה',
      'במהלך',
      'בתקופה',
      'בשנה',
      'בקורס',
      'בצבא',
      'באחד',
      'היה מצב',
      'עבדתי',
      'למדתי ב',
    ],
    StarPart.task: [
      'המשימה',
      'התפקיד שלי',
      'הייתי צריך',
      'הייתי צריכה',
      'היה עליי',
      'האחריות',
      'האתגר',
      'המטרה',
      'נדרשתי',
      'ביקשו ממני',
    ],
    StarPart.action: [
      'עשיתי',
      'החלטתי',
      'בניתי',
      'פיתחתי',
      'יזמתי',
      'הובלתי',
      'כתבתי',
      'פניתי',
      'תכננתי',
      'ארגנתי',
      'ניתחתי',
      'בדקתי',
      'הצעתי',
      'למדתי',
      'שיפרתי',
      'יישמתי',
    ],
    StarPart.result: [
      'התוצאה',
      'בסוף',
      'הצלחנו',
      'הצלחתי',
      'כתוצאה',
      'השתפר',
      'חסכנו',
      'חסכתי',
      'קיבלנו',
      'קיבלתי',
      'בזכות',
      'למדתי ש',
      'הסתיים',
    ],
  };

  @override
  List<String> get exampleMarkers => const [
    'למשל',
    'לדוגמה',
    'לדוגמא',
    'פרויקט',
    'בפעם',
    'מקרה',
  ];

  @override
  List<String> get connectors => const [
    'ראשית',
    'קודם',
    'לאחר מכן',
    'אחר כך',
    'בנוסף',
    'בסוף',
    'לכן',
    'כתוצאה',
    'בהמשך',
  ];

  @override
  String get introPrefix => 'ספרו קצת על עצמכם';

  @override
  Map<StarPart, String> get starLabels => const {
    StarPart.situation: 'מצב',
    StarPart.task: 'משימה',
    StarPart.action: 'פעולה',
    StarPart.result: 'תוצאה',
  };

  @override
  Map<StarPart, String> get starPlaceholders => const {
    StarPart.situation: '[באיזה מקום ובאיזו תקופה זה קרה?]',
    StarPart.task: '[מה היה התפקיד או האתגר שלכם?]',
    StarPart.action: '[מה עשיתם אתם, צעד אחר צעד?]',
    StarPart.result:
        '[מה השתנה בזכותכם? הוסיפו מספר, למשל: קיצרנו את זמן הטעינה ב-30%]',
  };

  @override
  List<String> get introLabels => const [
    'היום',
    'ניסיון רלוונטי',
    'למה המשרה הזו',
  ];

  @override
  List<String> get introPlaceholders => const [
    '[מי אתם היום, במשפט אחד: לימודים או תפקיד נוכחי]',
    '[פרויקט או ניסיון אחד שקשור למשרה]',
    '[למה המשרה הזו מתאימה לכם עכשיו]',
  ];

  @override
  String contentWithExample() =>
      'נתתם דוגמה מוחשית, וזה הופך את התשובה למשכנעת.';
  @override
  String contentRelevant(String word) =>
      'התשובה מתייחסת ישירות לשאלה (למשל "$word").';
  @override
  String contentWeak() =>
      'התחלתם לענות על השאלה. דוגמה מוחשית אחת תחזק את התשובה מאוד.';
  @override
  String structureStrong(List<StarPart> found) =>
      'התשובה בנויה בסדר ברור: יש בה ${partNames(found)}.';
  @override
  String structureWeak() => 'יש בתשובה התחלה של סיפור, וזה הבסיס למבנה טוב.';
  @override
  String clarityStrong() => 'המשפטים באורך טוב, וקל לעקוב אחרי התשובה.';
  @override
  String clarityWeak() => 'הרעיון המרכזי של התשובה מובן.';
  @override
  String languageClean() => 'הניסוח נקי ממילות מילוי ומתאים לראיון.';
  @override
  String languageFewFillers() => 'כמעט אין מילות מילוי, והניסוח מקצועי.';
  @override
  String languageWeak() => 'הטון של התשובה מכבד ומתאים לראיון.';

  @override
  String offTopic() =>
      'התשובה לא עונה ישירות על השאלה. פתחו במשפט שעונה עליה, ואז הרחיבו.';
  @override
  String noExample() =>
      'הוסיפו דוגמה מוחשית מהניסיון שלכם: פרויקט, מספר או תוצאה.';
  @override
  String tooShort() =>
      'הרחיבו את התשובה: 4 עד 6 משפטים הם אורך טוב לשאלת ראיון.';
  @override
  String tooLong() =>
      'קצרו את התשובה: בחרו דוגמה אחת והורידו פרטים שלא קשורים לשאלה.';
  @override
  String linkRequirement(String requirement) =>
      'קשרו את התשובה לדרישות המשרה, למשל: $requirement.';
  @override
  String closeWithJobLink() =>
      'סיימו במשפט שמחבר את הסיפור למשרה שאליה אתם מתראיינים.';
  @override
  String missingStarParts(List<StarPart> missing) =>
      'חסר בתשובה: ${partNames(missing)}. בנו אותה לפי STAR: מצב, משימה, פעולה, תוצאה.';
  @override
  String measurableResult() =>
      'הוסיפו מספר לתוצאה (זמן, אחוז, כמות) כדי להפוך אותה למדידה.';
  @override
  String moreOnActions() =>
      'קצרו את תיאור המצב והקדישו יותר מקום למה שאתם עשיתם.';
  @override
  String longSentences() => 'פצלו משפטים ארוכים: משפט אחד, רעיון אחד.';
  @override
  String choppySentences() =>
      'חברו משפטים קצרים מאוד בעזרת מילות קישור, כמו "לכן" ו"לאחר מכן".';
  @override
  String useConnectors() =>
      'השתמשו במילות קישור ("קודם", "לאחר מכן", "בסוף") כדי להוביל את המראיין.';
  @override
  String openWithSummary() =>
      'פתחו במשפט אחד שמסכם את התשובה כולה, ורק אחר כך פרטו.';
  @override
  String removeFillers(List<String> found) =>
      'הורידו מילות מילוי: ${found.map((w) => '"$w"').join(', ')}.';
  @override
  String avoidRepeating(String word) =>
      'המילה "$word" חוזרת הרבה פעמים. נסו לגוון.';
  @override
  String useJobTerms(String requirement) =>
      'השתמשו במונחים מהמודעה, כמו "$requirement", כדי להראות התאמה.';
  @override
  String readAloud() =>
      'קראו את התשובה בקול כדי לוודא שהיא נשמעת טבעית ולא משוננת.';

  @override
  List<String> get criterionNames => const [
    'תוכן',
    'מבנה',
    'בהירות',
    'שפה ומילות מילוי',
  ];
  @override
  String strongCriterion(String name, double average) =>
      'החוזקה הבולטת שלכם: $name (ממוצע ${average.toStringAsFixed(1)}).';
  @override
  String weakCriterion(String name, double average) =>
      'כדאי לחזק את ה$name (ממוצע ${average.toStringAsFixed(1)}).';

  @override
  String get disclaimer => 'המשוב נוצר אוטומטית ונועד לתרגול בלבד.';
}

class EnglishFeedbackTexts extends FeedbackTexts {
  const EnglishFeedbackTexts();

  @override
  List<String> get fillers => const [
    'um',
    'umm',
    'uh',
    'basically',
    'actually',
    'literally',
    'you know',
    'kind of',
    'sort of',
    'i mean',
  ];

  @override
  List<String> get stopwords => const [
    'the',
    'and',
    'for',
    'you',
    'your',
    'with',
    'that',
    'this',
    'was',
    'were',
    'are',
    'but',
    'not',
    'have',
    'had',
    'has',
    'from',
    'what',
    'how',
    'why',
    'did',
    'tell',
    'describe',
    'about',
    'into',
    'its',
    'our',
    'they',
    'them',
    'then',
    'there',
    'which',
    'when',
    'who',
    'give',
    'example',
  ];

  @override
  Map<StarPart, List<String>> get starMarkers => const {
    StarPart.situation: [
      'when i',
      'at my',
      'in my',
      'during',
      'while',
      'last year',
      'in a project',
      'i worked',
      'i was working',
    ],
    StarPart.task: [
      'my task',
      'my role',
      'i had to',
      'i needed to',
      'responsible for',
      'the challenge',
      'the goal',
      'was asked to',
    ],
    StarPart.action: [
      'i decided',
      'i built',
      'i developed',
      'i created',
      'i led',
      'i wrote',
      'i organized',
      'i planned',
      'i analyzed',
      'i suggested',
      'i implemented',
      'i improved',
      'i talked',
      'i contacted',
    ],
    StarPart.result: [
      'as a result',
      'in the end',
      'eventually',
      'we managed',
      'i managed',
      'resulted',
      'improved',
      'reduced',
      'increased',
      'saved',
      'i learned',
    ],
  };

  @override
  List<String> get exampleMarkers => const [
    'for example',
    'for instance',
    'project',
    'one time',
    'once',
  ];

  @override
  List<String> get connectors => const [
    'first',
    'then',
    'next',
    'after that',
    'finally',
    'therefore',
    'as a result',
    'also',
  ];

  @override
  String get introPrefix => 'tell me a little about yourself';

  @override
  Map<StarPart, String> get starLabels => const {
    StarPart.situation: 'Situation',
    StarPart.task: 'Task',
    StarPart.action: 'Action',
    StarPart.result: 'Result',
  };

  @override
  Map<StarPart, String> get starPlaceholders => const {
    StarPart.situation: '[Where and when did this happen?]',
    StarPart.task: '[What was your role or challenge?]',
    StarPart.action: '[What did you do, step by step?]',
    StarPart.result: '[What changed thanks to you? Add a number, e.g. "cut load time by 30%"]',
  };

  @override
  List<String> get introLabels => const [
    'Today',
    'Relevant experience',
    'Why this role',
  ];

  @override
  List<String> get introPlaceholders => const [
    '[Who you are today, in one sentence: studies or current role]',
    '[One project or experience related to the role]',
    '[Why this role fits you now]',
  ];

  @override
  String contentWithExample() =>
      'You gave a concrete example, which makes the answer convincing.';
  @override
  String contentRelevant(String word) =>
      'The answer addresses the question directly (e.g. "$word").';
  @override
  String contentWeak() =>
      'You started answering the question. One concrete example would make it much stronger.';
  @override
  String structureStrong(List<StarPart> found) =>
      'The answer follows a clear order: it has ${partNames(found)}.';
  @override
  String structureWeak() =>
      'The answer starts to tell a story, which is the basis of a good structure.';
  @override
  String clarityStrong() =>
      'Sentences are a good length, so the answer is easy to follow.';
  @override
  String clarityWeak() => 'The main idea of the answer comes across.';
  @override
  String languageClean() =>
      'The wording is free of filler words and suits an interview.';
  @override
  String languageFewFillers() =>
      'Almost no filler words, and the wording is professional.';
  @override
  String languageWeak() => 'The tone is polite and suits an interview.';

  @override
  String offTopic() =>
      'The answer does not address the question directly. Open with a sentence that answers it, then expand.';
  @override
  String noExample() =>
      'Add a concrete example from your experience: a project, a number or a result.';
  @override
  String tooShort() =>
      'Expand the answer: 4 to 6 sentences is a good length for an interview question.';
  @override
  String tooLong() =>
      'Shorten the answer: pick one example and drop details unrelated to the question.';
  @override
  String linkRequirement(String requirement) =>
      'Link the answer to the job requirements, for example: $requirement.';
  @override
  String closeWithJobLink() =>
      'End with a sentence that ties the story to the role you are applying for.';
  @override
  String missingStarParts(List<StarPart> missing) =>
      'Missing from the answer: ${partNames(missing)}. Build it with STAR: Situation, Task, Action, Result.';
  @override
  String measurableResult() =>
      'Add a number to the result (time, percent, amount) to make it measurable.';
  @override
  String moreOnActions() =>
      'Shorten the situation and spend more of the answer on what you did.';
  @override
  String longSentences() => 'Split long sentences: one sentence, one idea.';
  @override
  String choppySentences() =>
      'Join very short sentences with linking words such as "so" and "then".';
  @override
  String useConnectors() =>
      'Use linking words ("first", "then", "finally") to guide the interviewer.';
  @override
  String openWithSummary() =>
      'Open with one sentence that sums up the whole answer, then add details.';
  @override
  String removeFillers(List<String> found) =>
      'Remove filler words: ${found.map((w) => '"$w"').join(', ')}.';
  @override
  String avoidRepeating(String word) =>
      'The word "$word" repeats many times. Try to vary it.';
  @override
  String useJobTerms(String requirement) =>
      'Use terms from the job ad, such as "$requirement", to show a match.';
  @override
  String readAloud() =>
      'Read the answer aloud to check it sounds natural, not memorized.';

  @override
  List<String> get criterionNames => const [
    'content',
    'structure',
    'clarity',
    'language',
  ];
  @override
  String strongCriterion(String name, double average) =>
      'Your strongest area: $name (average ${average.toStringAsFixed(1)}).';
  @override
  String weakCriterion(String name, double average) =>
      'Work on your $name (average ${average.toStringAsFixed(1)}).';

  @override
  String get disclaimer =>
      'This feedback is generated automatically and is meant for practice only.';
}
