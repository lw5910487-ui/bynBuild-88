// نماذج البيانات

class Student {
  final int? id;
  final String name;
  final int classId;
  final String parentPhone;
  final String gender; // 'male' | 'female'

  Student({
    this.id,
    required this.name,
    required this.classId,
    required this.parentPhone,
    required this.gender,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'classId': classId,
        'parentPhone': parentPhone,
        'gender': gender,
      };

  factory Student.fromMap(Map<String, dynamic> m) => Student(
        id: m['id'],
        name: m['name'],
        classId: m['classId'],
        parentPhone: m['parentPhone'] ?? '',
        gender: m['gender'] ?? 'male',
      );
}

class ClassRoom {
  final int? id;
  final String name;
  final String gender; // 'male' | 'female' | 'mixed'

  ClassRoom({this.id, required this.name, this.gender = 'mixed'});

  Map<String, dynamic> toMap() =>
      {'id': id, 'name': name, 'gender': gender};

  factory ClassRoom.fromMap(Map<String, dynamic> m) =>
      ClassRoom(id: m['id'], name: m['name'], gender: m['gender'] ?? 'mixed');
}

class Teacher {
  final int? id;
  final String name;
  final String type; // 'male' | 'female'

  Teacher({this.id, required this.name, required this.type});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'type': type};

  factory Teacher.fromMap(Map<String, dynamic> m) =>
      Teacher(id: m['id'], name: m['name'], type: m['type']);
}

class AttendanceRecord {
  final int? id;
  final int studentId;
  final String date; // YYYY-MM-DD
  final String period; // اسم الحصة
  final String status; // 'present' | 'absent' | 'late'
  final String? note;

  AttendanceRecord({
    this.id,
    required this.studentId,
    required this.date,
    required this.period,
    required this.status,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'studentId': studentId,
        'date': date,
        'period': period,
        'status': status,
        'note': note,
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> m) => AttendanceRecord(
        id: m['id'],
        studentId: m['studentId'],
        date: m['date'],
        period: m['period'],
        status: m['status'],
        note: m['note'],
      );
}

class SchoolSettings {
  String schoolName;
  String? logoPath;
  int absenceThreshold; // نسبة الغياب المحددة %
  String rulesText; // اللائحة والإجراءات
  String whatsappTemplate; // قالب رسالة واتساب
  String adminPassword;
  String femaleTeacherPassword;
  String maleTeacherPassword;

  SchoolSettings({
    this.schoolName = 'اسم المدرسة',
    this.logoPath,
    this.absenceThreshold = 10,
    this.rulesText = '',
    this.whatsappTemplate =
        'السيد/ة ولي أمر الطالب/ة {name}، نحيطكم علمًا بأن ابنكم/ابنتكم {name} حالته اليوم بتاريخ {date}: {status}. ونشكر تعاونكم.',
    this.adminPassword = '147',
    this.femaleTeacherPassword = '334',
    this.maleTeacherPassword = '771',
  });

  Map<String, dynamic> toMap() => {
        'schoolName': schoolName,
        'logoPath': logoPath,
        'absenceThreshold': absenceThreshold,
        'rulesText': rulesText,
        'whatsappTemplate': whatsappTemplate,
        'adminPassword': adminPassword,
        'femaleTeacherPassword': femaleTeacherPassword,
        'maleTeacherPassword': maleTeacherPassword,
      };

  factory SchoolSettings.fromMap(Map<String, dynamic> m) => SchoolSettings(
        schoolName: m['schoolName'] ?? 'اسم المدرسة',
        logoPath: m['logoPath'],
        absenceThreshold: m['absenceThreshold'] ?? 10,
        rulesText: m['rulesText'] ?? '',
        whatsappTemplate: m['whatsappTemplate'] ?? '',
        adminPassword: m['adminPassword'] ?? '147',
        femaleTeacherPassword: m['femaleTeacherPassword'] ?? '334',
        maleTeacherPassword: m['maleTeacherPassword'] ?? '771',
      );
}

enum UserRole { admin, femaleTeacher, maleTeacher }
