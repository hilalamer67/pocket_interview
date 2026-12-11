/// What the AI read from the user's CV (feature 5). The PDF itself is never
/// kept; only this summary, without contact details.
class CvProfile {
  const CvProfile({
    required this.fileName,
    required this.summary,
    required this.skills,
    required this.experience,
    required this.projects,
    required this.updatedAt,
  });

  final String fileName;
  final String summary;
  final List<String> skills;
  final List<String> experience;
  final List<String> projects;
  final DateTime updatedAt;

  /// What the server needs to build questions from the CV.
  Map<String, dynamic> toAiJson() => {
    'summary': summary,
    'skills': skills,
    'experience': experience,
    'projects': projects,
  };

  Map<String, dynamic> toJson() => {
    ...toAiJson(),
    'fileName': fileName,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CvProfile.fromJson(Map<String, dynamic> json) => CvProfile(
    fileName: json['fileName'] as String,
    summary: json['summary'] as String? ?? '',
    skills: List<String>.from(json['skills'] as List),
    experience: List<String>.from(json['experience'] as List? ?? const []),
    projects: List<String>.from(json['projects'] as List? ?? const []),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}
