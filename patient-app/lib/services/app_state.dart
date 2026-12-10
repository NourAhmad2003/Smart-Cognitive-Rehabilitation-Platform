import 'dart:convert';

import 'package:flutter/material.dart';
import 'patient_api.dart';
import 'platform_storage.dart' as platform_storage;

// سجل التمرين
class ExerciseRecord {
  final String exerciseId;
  final String domain;
  final int level;
  final int score;
  final double durationSeconds;
  final DateTime completedAt;

  ExerciseRecord({
    required this.exerciseId,
    required this.domain,
    required this.level,
    required this.score,
    required this.durationSeconds,
    required this.completedAt,
  });

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'domain': domain,
        'level': level,
        'score': score,
        'durationSeconds': durationSeconds,
        'completedAt': completedAt.toIso8601String(),
      };

  factory ExerciseRecord.fromJson(Map<String, dynamic> json) => ExerciseRecord(
        exerciseId: json['exerciseId'],
        domain: json['domain'],
        level: json['level'],
        score: json['score'],
        durationSeconds: (json['durationSeconds'] as num).toDouble(),
        completedAt: DateTime.parse(json['completedAt']),
      );
}

// رسالة محادثة بين الطبيب والمريض
class ChatMessage {
  final String senderRole; // 'doctor' أو 'patient'
  final String senderName;
  final String text;
  final DateTime sentAt;
  bool readByDoctor;
  bool readByPatient;

  ChatMessage({
    required this.senderRole,
    required this.senderName,
    required this.text,
    required this.sentAt,
    this.readByDoctor = false,
    this.readByPatient = false,
  });

  bool get isFromDoctor => senderRole == 'doctor';

  Map<String, dynamic> toJson() => {
        'senderRole': senderRole,
        'senderName': senderName,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
        'readByDoctor': readByDoctor,
        'readByPatient': readByPatient,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        senderRole: json['senderRole'] ?? 'patient',
        senderName: json['senderName'] ?? '',
        text: json['text'] ?? '',
        sentAt: DateTime.parse(json['sentAt']),
        readByDoctor: json['readByDoctor'] ?? true,
        readByPatient: json['readByPatient'] ?? true,
      );
}

// تمرين يضيفه الطبيب للمريض
class AssignedExercise {
  final String id;
  final String title;
  final String domain;
  final String instructions;
  final int targetRepetitions;
  int completedRepetitions;
  final DateTime assignedAt;
  final DateTime? dueDate;
  final String doctorName;

  AssignedExercise({
    required this.id,
    required this.title,
    required this.domain,
    required this.instructions,
    required this.targetRepetitions,
    this.completedRepetitions = 0,
    required this.assignedAt,
    this.dueDate,
    required this.doctorName,
  });

  bool get isCompleted =>
      targetRepetitions > 0 && completedRepetitions >= targetRepetitions;

  double get progress => targetRepetitions <= 0
      ? 0
      : (completedRepetitions / targetRepetitions).clamp(0.0, 1.0).toDouble();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'domain': domain,
        'instructions': instructions,
        'targetRepetitions': targetRepetitions,
        'completedRepetitions': completedRepetitions,
        'assignedAt': assignedAt.toIso8601String(),
        'dueDate': dueDate?.toIso8601String(),
        'doctorName': doctorName,
      };

  factory AssignedExercise.fromJson(Map<String, dynamic> json) =>
      AssignedExercise(
        id: json['id'],
        title: json['title'] ?? '',
        domain: json['domain'] ?? '',
        instructions: json['instructions'] ?? '',
        targetRepetitions: json['targetRepetitions'] ?? 1,
        completedRepetitions: json['completedRepetitions'] ?? 0,
        assignedAt: DateTime.parse(json['assignedAt']),
        dueDate:
            json['dueDate'] == null ? null : DateTime.tryParse(json['dueDate']),
        doctorName: json['doctorName'] ?? '',
      );
}

class ScheduledRehabSession {
  final int id;
  final String type;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;

  const ScheduledRehabSession({
    required this.id,
    required this.type,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
  });

  factory ScheduledRehabSession.fromJson(Map<String, dynamic> json) =>
      ScheduledRehabSession(
        id: (json['id'] as num?)?.toInt() ?? 0,
        type: '${json['type'] ?? 'جلسة تأهيل معرفي'}',
        scheduledAt:
            DateTime.tryParse('${json['scheduledAt'] ?? ''}')?.toLocal() ??
                DateTime.now(),
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 30,
        status: '${json['status'] ?? 'مجدولة'}',
      );
}

class PatientAssessmentSnapshot {
  final int id;
  final String type;
  final DateTime assessedAt;
  final int durationMinutes;
  final int score;
  final String status;
  final Map<String, int> domainScores;

  const PatientAssessmentSnapshot(
      {required this.id,
      required this.type,
      required this.assessedAt,
      required this.durationMinutes,
      required this.score,
      required this.status,
      required this.domainScores});

  factory PatientAssessmentSnapshot.fromJson(Map<String, dynamic> json) {
    final rawScores =
        Map<String, dynamic>.from((json['domainScores'] as Map?) ?? const {});
    return PatientAssessmentSnapshot(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: '${json['type'] ?? 'تقييم معرفي'}',
      assessedAt: DateTime.tryParse('${json['assessedAt'] ?? ''}')?.toLocal() ??
          DateTime.now(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.round() ?? 0,
      status: '${json['status'] ?? ''}',
      domainScores: rawScores.map((key, value) => MapEntry(
          key, value is num ? value.round() : int.tryParse('$value') ?? 0)),
    );
  }
}

// ملاحظة يكتبها الطبيب في ملف المريض
class DoctorNote {
  final String text;
  final DateTime createdAt;
  final String doctorName;

  DoctorNote({
    required this.text,
    required this.createdAt,
    required this.doctorName,
  });

  Map<String, dynamic> toJson() => {
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'doctorName': doctorName,
      };

  factory DoctorNote.fromJson(Map<String, dynamic> json) => DoctorNote(
        text: json['text'] ?? '',
        createdAt: DateTime.parse(json['createdAt']),
        doctorName: json['doctorName'] ?? '',
      );
}

// حساب الطبيب
class DoctorUser {
  String fullName;
  final String email;
  String password;
  String specialty;
  String hospital;
  String phone;

  DoctorUser({
    required this.fullName,
    required this.email,
    required this.password,
    required this.specialty,
    required this.hospital,
    required this.phone,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'specialty': specialty,
        'hospital': hospital,
        'phone': phone,
      };

  factory DoctorUser.fromJson(Map<String, dynamic> json) => DoctorUser(
        fullName: json['fullName'] ?? '',
        email: json['email'] ?? '',
        password: json['password'] ?? '',
        specialty: json['specialty'] ?? '',
        hospital: json['hospital'] ?? '',
        phone: json['phone'] ?? '',
      );
}

// ملف المريض
class PatientUser {
  String fullName;
  String email;
  final String patientCode;
  int? serverId;
  int currentLevel;
  String assessmentStatus;
  Map<String, int> baselineScores;
  DateTime? baselineAssessedAt;
  String clinicianPlanNote;
  int doctorAssignedSessions;
  List<ExerciseRecord> history;
  Map<String, bool> schedule;
  List<String> assignedDomains;
  List<Map<String, dynamic>> aiNotifications;
  List<AssignedExercise> assignedExercises;
  List<ChatMessage> chatMessages;
  List<DoctorNote> doctorNotes;
  List<ScheduledRehabSession> appointments;
  List<PatientAssessmentSnapshot> assessments;

  // بيانات الملف الشخصي
  String phone;
  int age;
  String gender;
  String strokeDate;
  String diagnosis;
  String affectedSide;
  String emergencyContact;
  String address;
  String nextAppointment;
  String doctorName;

  PatientUser({
    required this.fullName,
    required this.email,
    required this.patientCode,
    this.serverId,
    this.currentLevel = 1,
    this.assessmentStatus = 'not_started',
    Map<String, int>? baselineScores,
    this.baselineAssessedAt,
    this.clinicianPlanNote = '',
    this.doctorAssignedSessions = 24,
    List<ExerciseRecord>? history,
    Map<String, bool>? schedule,
    List<String>? assignedDomains,
    List<Map<String, dynamic>>? aiNotifications,
    List<AssignedExercise>? assignedExercises,
    List<ChatMessage>? chatMessages,
    List<DoctorNote>? doctorNotes,
    List<ScheduledRehabSession>? appointments,
    List<PatientAssessmentSnapshot>? assessments,
    this.phone = '',
    this.age = 0,
    this.gender = '',
    this.strokeDate = '',
    this.diagnosis = '',
    this.affectedSide = '',
    this.emergencyContact = '',
    this.address = '',
    this.nextAppointment = '',
    this.doctorName = '',
  })  : history = history ?? [],
        baselineScores = baselineScores ?? {},
        schedule = schedule ?? {},
        assignedDomains = assignedDomains ?? [],
        aiNotifications = aiNotifications ?? [],
        assignedExercises = assignedExercises ?? [],
        chatMessages = chatMessages ?? [],
        doctorNotes = doctorNotes ?? [],
        appointments = appointments ?? [],
        assessments = assessments ?? [];

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'patientCode': patientCode,
        'serverId': serverId,
        'currentLevel': currentLevel,
        'assessmentStatus': assessmentStatus,
        'baselineScores': baselineScores,
        'baselineAssessedAt': baselineAssessedAt?.toIso8601String(),
        'clinicianPlanNote': clinicianPlanNote,
        'doctorAssignedSessions': doctorAssignedSessions,
        'history': history.map((e) => e.toJson()).toList(),
        'schedule': schedule,
        'assignedDomains': assignedDomains,
        'aiNotifications': aiNotifications,
        'assignedExercises': assignedExercises.map((e) => e.toJson()).toList(),
        'chatMessages': chatMessages.map((e) => e.toJson()).toList(),
        'doctorNotes': doctorNotes.map((e) => e.toJson()).toList(),
        'appointments': appointments
            .map((e) => {
                  'id': e.id,
                  'type': e.type,
                  'scheduledAt': e.scheduledAt.toIso8601String(),
                  'durationMinutes': e.durationMinutes,
                  'status': e.status,
                })
            .toList(),
        'assessments': assessments
            .map((e) => {
                  'id': e.id,
                  'type': e.type,
                  'assessedAt': e.assessedAt.toIso8601String(),
                  'durationMinutes': e.durationMinutes,
                  'score': e.score,
                  'status': e.status,
                  'domainScores': e.domainScores,
                })
            .toList(),
        'phone': phone,
        'age': age,
        'gender': gender,
        'strokeDate': strokeDate,
        'diagnosis': diagnosis,
        'affectedSide': affectedSide,
        'emergencyContact': emergencyContact,
        'address': address,
        'nextAppointment': nextAppointment,
        'doctorName': doctorName,
      };

  factory PatientUser.fromJson(Map<String, dynamic> json) => PatientUser(
        fullName: json['fullName'] ?? '',
        email: json['email'] ?? '',
        patientCode: json['patientCode'] ?? '',
        serverId: (json['serverId'] as num?)?.toInt(),
        currentLevel: json['currentLevel'] ?? 1,
        assessmentStatus: json['assessmentStatus'] ?? 'not_started',
        baselineScores: Map<String, int>.from(json['baselineScores'] ?? {}),
        baselineAssessedAt: json['baselineAssessedAt'] == null
            ? null
            : DateTime.tryParse(json['baselineAssessedAt']),
        clinicianPlanNote: json['clinicianPlanNote'] ?? '',
        doctorAssignedSessions: json['doctorAssignedSessions'] ?? 24,
        history: ((json['history'] as List?) ?? [])
            .map((e) => ExerciseRecord.fromJson(e))
            .toList(),
        schedule: Map<String, bool>.from(json['schedule'] ?? {}),
        assignedDomains: List<String>.from(json['assignedDomains'] ?? [])
            .where(AppState.cognitiveDomains.contains)
            .toList(),
        aiNotifications: List<Map<String, dynamic>>.from(
          (json['aiNotifications'] as List?) ?? const [],
        ),
        assignedExercises: ((json['assignedExercises'] as List?) ?? [])
            .map((e) => AssignedExercise.fromJson(e))
            .toList(),
        chatMessages: ((json['chatMessages'] as List?) ?? [])
            .map((e) => ChatMessage.fromJson(e))
            .toList(),
        doctorNotes: ((json['doctorNotes'] as List?) ?? [])
            .map((e) => DoctorNote.fromJson(e))
            .toList(),
        appointments: ((json['appointments'] as List?) ?? [])
            .map((e) =>
                ScheduledRehabSession.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        assessments: ((json['assessments'] as List?) ?? [])
            .map((e) => PatientAssessmentSnapshot.fromJson(
                Map<String, dynamic>.from(e)))
            .toList(),
        phone: json['phone'] ?? '',
        age: json['age'] ?? 0,
        gender: json['gender'] ?? '',
        strokeDate: json['strokeDate'] ?? '',
        diagnosis: json['diagnosis'] ?? '',
        affectedSide: json['affectedSide'] ?? '',
        emergencyContact: json['emergencyContact'] ?? '',
        address: json['address'] ?? '',
        nextAppointment: json['nextAppointment'] ?? '',
        doctorName: json['doctorName'] ?? '',
      );
}

class AppState extends ChangeNotifier {
  static final AppState instance = AppState();

  static const String demoDoctorEmail = 'doctor@rehab.app';
  static const String demoDoctorPassword = '123456';
  String? _pendingAssignedExerciseSlug;

  void setPendingAssignedExercise(String slug) {
    _pendingAssignedExerciseSlug = slug;
  }

  static const List<String> cognitiveDomains = [
    'الذاكرة',
    'الانتباه',
    'سرعة الاستجابة',
    'حل المشكلات',
    'الإدراك البصري',
  ];

  ThemeMode themeMode = ThemeMode.light;
  ThemeMode doctorThemeMode = ThemeMode.light;
  Locale locale = const Locale('ar');
  bool soundEffectsEnabled = false;
  Map<String, PatientUser> _registeredPatients = {};
  PatientUser? activeUser;
  DoctorUser? activeDoctor;
  late final Future<void> ready;

  Map<String, DoctorUser> _registeredDoctors = {
    demoDoctorEmail: DoctorUser(
      fullName: 'د. سارة العلي',
      email: demoDoctorEmail,
      password: demoDoctorPassword,
      specialty: 'أخصائية التأهيل المعرفي',
      hospital: 'مركز الأمل للتأهيل العصبي',
      phone: '0599000000',
    ),
  };

  bool get isLoggedIn => activeUser != null;
  bool get isDoctorLoggedIn => activeDoctor != null;
  bool get isArabic => locale.languageCode == 'ar';

  AppState() {
    ready = _loadData();
  }

  String get clinicalDisclaimer => tr(
        'هذه المنصة أداة مساعدة للتأهيل والمتابعة المعرفية ولا تُعد بديلاً عن التشخيص الطبي أو تقييم الطبيب.',
        'This platform is a support tool for cognitive rehabilitation and does not replace medical diagnosis or professional evaluation.',
      );

  Future<void> _loadData() async {
    try {
      final savedTheme = await platform_storage.read('app_theme_v1');
      final savedLocale = await platform_storage.read('app_locale_v1');
      final savedSound = await platform_storage.read('sound_effects_v1');
      if (savedTheme == 'dark') themeMode = ThemeMode.dark;
      final savedDoctorTheme = await platform_storage.read('doctor_theme_v1');
      if (savedDoctorTheme == 'dark') doctorThemeMode = ThemeMode.dark;
      if (savedLocale == 'en' || savedLocale == 'ar')
        locale = Locale(savedLocale!);
      soundEffectsEnabled = savedSound == 'true';
      final data = await platform_storage.read('patients_data_final_v10.json');
      if (data != null) {
        final decoded = json.decode(data) as Map<String, dynamic>;
        _registeredPatients = decoded.map(
          (key, value) => MapEntry(key, PatientUser.fromJson(value)),
        );
        // Rewrite older local data without any legacy plaintext patient passwords.
        await _saveData();
      } else {
        // بيانات تجريبية عند أول تشغيل لتسهيل معاينة لوحة الطبيب
        _registeredPatients = _seedDemoPatients();
        await _saveData();
      }
    } catch (e) {
      debugPrint('Error loading patients: $e');
      _registeredPatients = _seedDemoPatients();
    }

    try {
      final data = await platform_storage.read('doctors_data_v1.json');
      if (data != null) {
        final decoded = json.decode(data) as Map<String, dynamic>;
        _registeredDoctors.addAll(
          decoded.map(
            (key, value) => MapEntry(key, DoctorUser.fromJson(value)),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error loading doctors: $e');
    }

    // Restore the patient's session after local account data is loaded so a
    // browser refresh returns to the same signed-in screen.
    try {
      final email = await platform_storage.read('patient_session_email_v1');
      final patientCode =
          await platform_storage.read('patient_session_code_v1');
      final token = await platform_storage.read('patient_session_token_v1');
      final key = email?.trim().toLowerCase();
      final patient = key == null ? null : _registeredPatients[key];
      if (patient != null &&
          patientCode == patient.patientCode &&
          token != null &&
          token.isNotEmpty) {
        PatientApi.instance.setAccessToken(token);
        activeUser = patient;
      } else {
        await platform_storage.write('patient_session_email_v1', '');
        await platform_storage.write('patient_session_code_v1', '');
        await platform_storage.write('patient_session_token_v1', '');
      }
    } catch (e) {
      debugPrint('Error restoring patient session: $e');
    }

    notifyListeners();
  }

  Future<void> _saveData() async {
    try {
      final data = json.encode(
        _registeredPatients.map((key, value) => MapEntry(key, value.toJson())),
      );
      await platform_storage.write('patients_data_final_v10.json', data);
    } catch (e) {
      debugPrint('Error saving: $e');
    }
  }

  Future<void> _saveDoctors() async {
    try {
      final data = json.encode(
        _registeredDoctors.map((key, value) => MapEntry(key, value.toJson())),
      );
      await platform_storage.write('doctors_data_v1.json', data);
    } catch (e) {
      debugPrint('Error saving doctors: $e');
    }
  }

  Future<bool> loginUser(String email, String password) async {
    final key = email.trim().toLowerCase();
    try {
      final auth =
          await PatientApi.instance.login(email: key, password: password);
      final token = auth['accessToken'] as String;
      final patientCode =
          PatientApi.normalizePatientCode(auth['patientCode'] as String);
      PatientApi.instance.setAccessToken(token);
      var patient = _registeredPatients[key];
      if (patient == null || patient.patientCode != patientCode) {
        final home = await PatientApi.instance.getHome(patientCode);
        final remote = Map<String, dynamic>.from(home['patient'] as Map);
        patient = PatientUser(
          fullName: (remote['name'] as String?) ?? '',
          email: key,
          patientCode: patientCode,
          age: (remote['age'] as num?)?.toInt() ?? 0,
          phone: (remote['phone'] as String?) ?? '',
          gender: (remote['gender'] as String?) ?? '',
          diagnosis: (remote['diagnosis'] as String?) ?? '',
          doctorName: (remote['doctorName'] as String?) ?? '',
        );
        _registeredPatients[key] = patient;
      }
      activeDoctor = null;
      activeUser = patient;
      await _saveData();
      await platform_storage.write('patient_session_email_v1', key);
      await platform_storage.write(
          'patient_session_code_v1', patient.patientCode);
      await platform_storage.write('patient_session_token_v1', token);
      notifyListeners();
      await refreshPatientPortalData();
      return true;
    } catch (error) {
      PatientApi.instance.setAccessToken(null);
      debugPrint('Patient login failed: $error');
      return false;
    }
  }

  /// Syncs the linked patient record, clinician assessment and active plan.
  /// The local profile remains usable if the development API is unavailable.
  Future<bool> refreshPatientPortalData() async {
    final patient = activeUser;
    if (patient == null || patient.patientCode.isEmpty) return false;
    try {
      final home = await PatientApi.instance.getHome(patient.patientCode);
      final remote = Map<String, dynamic>.from(home['patient'] as Map);
      patient.fullName = (remote['name'] as String?) ?? patient.fullName;
      patient.age = (remote['age'] as num?)?.toInt() ?? 0;
      patient.phone = (remote['phone'] as String?) ?? patient.phone;
      patient.gender = (remote['gender'] as String?) ?? patient.gender;
      patient.strokeDate =
          (remote['strokeDate'] as String?) ?? patient.strokeDate;
      patient.affectedSide =
          (remote['affectedSide'] as String?) ?? patient.affectedSide;
      patient.emergencyContact =
          (remote['emergencyContact'] as String?) ?? patient.emergencyContact;
      patient.address = (remote['address'] as String?) ?? patient.address;
      patient.diagnosis = (remote['diagnosis'] as String?) ??
          (remote['condition'] as String?) ??
          patient.diagnosis;
      patient.doctorName = (remote['doctorName'] as String?)?.isNotEmpty == true
          ? remote['doctorName'] as String
          : patient.doctorName;
      patient.assessments = ((home['assessments'] as List?) ?? const [])
          .map((value) => PatientAssessmentSnapshot.fromJson(
              Map<String, dynamic>.from(value as Map)))
          .toList();
      patient.currentLevel =
          _trainingLevel(remote['currentLevel'] ?? remote['level']);
      patient.assessmentStatus = _assessmentState(remote['assessmentStatus']);
      patient.clinicianPlanNote = (remote['planNote'] as String?) ?? '';

      final rawScores = Map<String, dynamic>.from(
        (remote['baselineScores'] as Map?) ?? const {},
      );
      patient.baselineScores = rawScores.map((key, value) => MapEntry(
            _domainLabel(key),
            value is num ? value.round() : int.tryParse('$value') ?? 0,
          ));

      final remoteResults = (home['results'] as List?) ?? const [];
      for (final raw in remoteResults) {
        final result = Map<String, dynamic>.from(raw as Map);
        final slug = '${result['exerciseSlug'] ?? ''}';
        final domain = _domainLabel('${result['domain'] ?? ''}');
        final score = (result['score'] as num?)?.round() ?? 0;
        final completedAt =
            DateTime.tryParse('${result['completedAt'] ?? ''}')?.toLocal();
        if (slug.isEmpty || completedAt == null) continue;
        final alreadyStored = patient.history.any((item) =>
            item.domain == domain &&
            item.score == score &&
            item.completedAt.difference(completedAt).inSeconds.abs() <= 2);
        if (!alreadyStored) {
          patient.history.add(ExerciseRecord(
            exerciseId: slug,
            domain: domain,
            level: (result['level'] as num?)?.toInt() ?? patient.currentLevel,
            score: score,
            durationSeconds:
                (result['durationSeconds'] as num?)?.toDouble() ?? 0,
            completedAt: completedAt,
          ));
        }
      }

      final rawDomains = (remote['assignedDomains'] as List?) ?? const [];
      patient.assignedDomains = rawDomains
          .map((value) => _domainLabel('$value'))
          .where(cognitiveDomains.contains)
          .toSet()
          .toList();

      final plan = home['plan'] as Map?;
      patient.appointments = ((home['sessions'] as List?) ?? const [])
          .map((value) => ScheduledRehabSession.fromJson(
              Map<String, dynamic>.from(value as Map)))
          .toList();
      final upcomingAppointments = patient.appointments
          .where((item) =>
              item.status == 'مجدولة' &&
              item.scheduledAt.isAfter(DateTime.now()))
          .toList();
      upcomingAppointments
          .sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      final nextAppointment =
          upcomingAppointments.isEmpty ? null : upcomingAppointments.first;
      patient.nextAppointment = nextAppointment == null
          ? ''
          : _appointmentLabel(nextAppointment.scheduledAt);
      final rawExercises = (plan?['exercises'] as List?) ?? const [];
      final oldById = {
        for (final item in patient.assignedExercises) item.id: item
      };
      patient.assignedExercises = rawExercises.map((value) {
        final item = Map<String, dynamic>.from(value as Map);
        final id = '${item['slug'] ?? item['id']}';
        final old = oldById[id];
        return AssignedExercise(
          id: id,
          title: '${item['title'] ?? ''}',
          domain: _domainLabel('${item['domain'] ?? ''}'),
          instructions: '${item['description'] ?? ''}',
          targetRepetitions: old?.targetRepetitions ?? 1,
          completedRepetitions: old?.completedRepetitions ?? 0,
          assignedAt: old?.assignedAt ?? DateTime.now(),
          dueDate: old?.dueDate,
          doctorName: patient.doctorName,
        );
      }).toList();
      final resultCounts = <String, int>{};
      for (final raw in (home['results'] as List?) ?? const []) {
        final result = Map<String, dynamic>.from(raw as Map);
        final slug = '${result['exerciseSlug'] ?? ''}';
        if (slug.isNotEmpty) resultCounts[slug] = (resultCounts[slug] ?? 0) + 1;
      }
      for (final exercise in patient.assignedExercises) {
        exercise.completedRepetitions = resultCounts[exercise.id] ?? 0;
      }
      try {
        final remoteNotices =
            await PatientApi.instance.getPatientNotifications();
        final previousReadState = {
          for (final item in patient.aiNotifications)
            if (item['remoteId'] != null && item['isRead'] == true)
              '${item['remoteId']}': true,
        };
        patient.aiNotifications = [
          ...patient.aiNotifications.where((item) => item['remoteId'] == null),
          ...remoteNotices.map((item) {
            final id = '${item['id']}';
            return {
                'remoteId': item['id'],
                'title': item['title'] ?? '',
                'message': item['text'] ?? '',
                'time': item['createdAt'] ?? DateTime.now().toIso8601String(),
                'isAlert': false,
                'isRemote': true,
                'isRead': item['read'] == true || previousReadState[id] == true,
              };
          }),
        ];
      } catch (error) {
        debugPrint('Patient messages sync failed: $error');
      }
      final sessionsPerWeek = plan?['sessionsPerWeek'];
      if (sessionsPerWeek is num) {
        patient.doctorAssignedSessions = sessionsPerWeek.toInt();
      }
      await _saveData();
      notifyListeners();
      return true;
    } catch (error) {
      debugPrint('Patient portal sync failed: $error');
      return false;
    }
  }

  int _trainingLevel(dynamic value) {
    if (value is num) return value.round().clamp(1, 3).toInt();
    switch ('$value'.trim()) {
      case 'مبتدئ':
      case 'beginner':
      case '1':
        return 1;
      case 'متقدم':
      case 'advanced':
      case '3':
        return 3;
      case 'متوسط':
      case 'intermediate':
      case '2':
      default:
        return 2;
    }
  }

  String _assessmentState(dynamic value) {
    switch ('$value') {
      case 'pending_review':
      case 'بانتظار المراجعة':
        return 'pending_review';
      case 'reviewed':
        return 'reviewed';
      case 'not_started':
      default:
        return 'not_started';
    }
  }

  String _domainLabel(String value) =>
      const {
        'memory': 'الذاكرة',
        'attention': 'الانتباه',
        'reaction_speed': 'سرعة الاستجابة',
        'problem_solving': 'حل المشكلات',
        'visual_perception': 'الإدراك البصري',
      }[value] ??
      value;

  void saveInitialAssessment(Map<String, int> scores) {
    final patient = activeUser;
    if (patient == null) return;
    patient.baselineScores = Map<String, int>.from(scores);
    patient.baselineAssessedAt = DateTime.now();
    patient.assessmentStatus = 'pending_review';
    _saveData();
    final apiScores =
        scores.map((key, value) => MapEntry(_domainId(key), value));
    PatientApi.instance
        .submitAssessment(patientCode: patient.patientCode, scores: apiScores)
        .then((_) {
      patient.assessmentStatus = 'pending_review';
      notifyListeners();
    }).catchError((error) {
      _addAIInsight(
          'تعذر إرسال التقييم الآن. ستبقى النتيجة محفوظة على هذا الجهاز.',
          true);
      notifyListeners();
    });
    notifyListeners();
  }

  void approveInitialAssessment({
    required PatientUser patient,
    required int level,
    required List<String> domains,
    required String planNote,
  }) {
    patient.currentLevel = level < 1 ? 1 : (level > 3 ? 3 : level);
    patient.assignedDomains = List<String>.from(domains.toSet());
    patient.clinicianPlanNote = planNote.trim();
    patient.assessmentStatus = 'reviewed';
    patient.doctorName = activeDoctor?.fullName ?? patient.doctorName;
    _saveData();
    notifyListeners();
  }

  bool loginDoctor(String email, String password) {
    final key = email.trim().toLowerCase();
    final doctor = _registeredDoctors[key];
    if (doctor != null && doctor.password == password) {
      activeUser = null;
      activeDoctor = doctor;
      refreshTherapistPatients();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> refreshTherapistPatients() async {
    try {
      final remotePatients = await PatientApi.instance.getTherapistPatients();
      final remoteSessions = await PatientApi.instance.getTherapistSessions();
      final previous = {
        for (final p in _registeredPatients.values)
          p.patientCode.toUpperCase(): p
      };
      final sessionsByPatient = <int, List<ScheduledRehabSession>>{};
      for (final raw in remoteSessions) {
        final patientId = (raw['patientId'] as num?)?.toInt();
        if (patientId == null) continue;
        sessionsByPatient
            .putIfAbsent(patientId, () => [])
            .add(ScheduledRehabSession.fromJson(raw));
      }
      final next = <String, PatientUser>{};
      for (final raw in remotePatients) {
        final code =
            PatientApi.normalizePatientCode('${raw['patientCode'] ?? ''}');
        if (code.isEmpty) continue;
        final old = previous[code];
        final id = (raw['id'] as num?)?.toInt();
        final patient = PatientUser(
          fullName: '${raw['name'] ?? old?.fullName ?? ''}',
          email: '${raw['email'] ?? old?.email ?? ''}',
          patientCode: code,
          serverId: id,
          currentLevel: old?.currentLevel ?? 1,
          assessmentStatus:
              '${raw['assessmentStatus'] ?? old?.assessmentStatus ?? 'not_started'}',
          baselineScores: old?.baselineScores ?? {},
          baselineAssessedAt: old?.baselineAssessedAt,
          clinicianPlanNote:
              '${raw['clinicianPlanNote'] ?? old?.clinicianPlanNote ?? ''}',
          doctorAssignedSessions: old?.doctorAssignedSessions ?? 24,
          history: old?.history,
          schedule: old?.schedule,
          assignedDomains:
              (raw['assignedDomains'] as List?)?.map((x) => '$x').toList() ??
                  old?.assignedDomains,
          aiNotifications: old?.aiNotifications,
          assignedExercises: old?.assignedExercises,
          chatMessages: old?.chatMessages,
          doctorNotes: old?.doctorNotes,
          assessments: old?.assessments,
          age: (raw['age'] as num?)?.toInt() ?? old?.age ?? 0,
          phone: '${raw['phone'] ?? old?.phone ?? ''}',
          gender: '${raw['gender'] ?? old?.gender ?? ''}',
          strokeDate: '${raw['strokeDate'] ?? old?.strokeDate ?? ''}',
          diagnosis:
              '${raw['diagnosis'] ?? old?.diagnosis ?? raw['condition'] ?? ''}',
          affectedSide: '${raw['affectedSide'] ?? old?.affectedSide ?? ''}',
          emergencyContact:
              '${raw['emergencyContact'] ?? old?.emergencyContact ?? ''}',
          address: '${raw['address'] ?? old?.address ?? ''}',
          nextAppointment: old?.nextAppointment ?? '',
          doctorName: activeDoctor?.fullName ?? old?.doctorName ?? '',
        );
        patient.appointments = sessionsByPatient[id] ?? [];
        final upcoming = patient.appointments
            .where((s) =>
                s.status == 'مجدولة' && s.scheduledAt.isAfter(DateTime.now()))
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        patient.nextAppointment = upcoming.isEmpty
            ? ''
            : _appointmentLabel(upcoming.first.scheduledAt);
        final key = patient.email.trim().isEmpty
            ? code.toLowerCase()
            : patient.email.trim().toLowerCase();
        next[key] = patient;
      }
      _registeredPatients = next;
      await _saveData();
      notifyListeners();
      return true;
    } catch (error) {
      debugPrint('Therapist patient sync failed: $error');
      return false;
    }
  }

  Future<bool> createTherapistAppointment(
      PatientUser patient, DateTime scheduledAt) async {
    final id = patient.serverId;
    if (id == null) return false;
    try {
      await PatientApi.instance
          .createTherapistSession(patientId: id, scheduledAt: scheduledAt);
      await refreshTherapistPatients();
      return true;
    } catch (error) {
      debugPrint('Therapist appointment save failed: $error');
      return false;
    }
  }

  String _appointmentLabel(DateTime value) {
    final local = value.toLocal();
    final date =
        '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}';
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }

  void logout() {
    PatientApi.instance.logout();
    platform_storage.write('patient_session_email_v1', '');
    platform_storage.write('patient_session_code_v1', '');
    platform_storage.write('patient_session_token_v1', '');
    activeUser = null;
    notifyListeners();
  }

  void logoutDoctor() {
    activeDoctor = null;
    notifyListeners();
  }

  void updateDoctorProfile({
    required String fullName,
    required String specialty,
    required String hospital,
    required String phone,
  }) {
    final doctor = activeDoctor;
    if (doctor == null) return;
    doctor.fullName = fullName;
    doctor.specialty = specialty;
    doctor.hospital = hospital;
    doctor.phone = phone;
    _saveDoctors();
    notifyListeners();
  }

  ThemeMode get activeThemeMode => isDoctorLoggedIn ? doctorThemeMode : themeMode;

  void setThemeMode(bool dark) {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    platform_storage.write('app_theme_v1', dark ? 'dark' : 'light');
    notifyListeners();
  }

  void setDoctorThemeMode(bool dark) {
    doctorThemeMode = dark ? ThemeMode.dark : ThemeMode.light;
    platform_storage.write('doctor_theme_v1', dark ? 'dark' : 'light');
    notifyListeners();
  }

  void setLocale(String languageCode) {
    locale = Locale(languageCode);
    platform_storage.write('app_locale_v1', languageCode);
    notifyListeners();
  }

  void setSoundEffects(bool enabled) {
    soundEffectsEnabled = enabled;
    platform_storage.write('sound_effects_v1', enabled ? 'true' : 'false');
    notifyListeners();
  }

  void logExerciseAttempt({
    required String exerciseId,
    required String domain,
    required int level,
    required int score,
    required double durationSeconds,
  }) {
    if (activeUser == null) return;
    activeUser!.history.add(
      ExerciseRecord(
        exerciseId: exerciseId,
        domain: domain,
        level: level,
        score: score,
        durationSeconds: durationSeconds,
        completedAt: DateTime.now(),
      ),
    );
    _runAIAdaptationEngine(domain);
    _saveData();
    final pendingSlug = _pendingAssignedExerciseSlug;
    AssignedExercise? assigned;
    for (final item in activeUser!.assignedExercises) {
      if (item.id == pendingSlug && item.domain == domain) {
        assigned = item;
        break;
      }
    }
    if (assigned != null && !assigned.isCompleted)
      assigned.completedRepetitions++;
    final slug = assigned?.id ?? _exerciseSlug(exerciseId, domain);
    _pendingAssignedExerciseSlug = null;
    PatientApi.instance
        .submitExerciseResult(
      patientCode: activeUser!.patientCode,
      exerciseSlug: slug,
      domain: _domainId(domain),
      level: level,
      score: score,
      durationSeconds: durationSeconds,
    )
        .catchError((error) {
      _addAIInsight('تعذر مزامنة نتيجة التمرين الآن؛ حُفظت محلياً.', true);
      notifyListeners();
      return <String, dynamic>{};
    });
    notifyListeners();
  }

  String _domainId(String domain) =>
      const {
        'الذاكرة': 'memory',
        'الانتباه': 'attention',
        'سرعة الاستجابة': 'reaction_speed',
        'حل المشكلات': 'problem_solving',
        'الإدراك البصري': 'visual_perception',
      }[domain] ??
      domain;

  String _exerciseSlug(String exerciseId, String domain) {
    if (exerciseId.startsWith('memory')) return 'memory_sequence';
    if (exerciseId.startsWith('attention')) return 'attention_target';
    if (exerciseId.startsWith('reaction')) return 'reaction_tap';
    if (exerciseId.startsWith('problem')) return 'problem_order';
    if (exerciseId.startsWith('visual')) return 'visual_match';
    return const {
          'الذاكرة': 'memory_sequence',
          'الانتباه': 'attention_target',
          'سرعة الاستجابة': 'reaction_tap',
          'حل المشكلات': 'problem_order',
          'الإدراك البصري': 'visual_match',
        }[domain] ??
        'memory_sequence';
  }

  void _runAIAdaptationEngine(String domain) {
    final history = activeUser!.history
        .where(
          (r) => r.domain == domain && !r.exerciseId.startsWith('init_eval_'),
        )
        .toList();
    if (history.length < 2) return;
    final last = history.last;
    final prev = history[history.length - 2];
    if (last.score >= 85 && prev.score >= 80) {
      _addAIInsight(
        tr(
          'أداء جيد في $domain؛ يمكن للطبيب مراجعة مستوى التمرين.',
          'Strong performance in $domain; the therapist can review exercise difficulty.',
        ),
        false,
      );
    } else if (last.score < 50 && prev.score < 50) {
      _addAIInsight(
        tr(
          'قد يحتاج تمرين $domain إلى مراجعة من الطبيب.',
          'The therapist may need to review the $domain exercise.',
        ),
        false,
      );
    }
    if (last.score < prev.score - 25) {
      _addAIInsight(
        tr('تنبيه: تراجع في $domain.', 'Warning: decline in $domain.'),
        true,
      );
    }
  }

  void _addAIInsight(String msg, bool isAlert) {
    activeUser?.aiNotifications.insert(0, {
      'message': msg,
      'time': DateTime.now().toIso8601String(),
      'isAlert': isAlert,
    });
  }

  // ===================== المرضى والطبيب =====================

  List<PatientUser> get patients => _registeredPatients.values.toList();

  PatientUser? patientByEmail(String email) {
    final key = email.trim().toLowerCase();
    final direct = _registeredPatients[key];
    if (direct != null) return direct;
    for (final patient in _registeredPatients.values) {
      if (patient.patientCode.toLowerCase() == key) return patient;
    }
    return null;
  }

  int patientAverage(PatientUser patient) {
    final records = patient.history
        .where((record) => !record.exerciseId.startsWith('init_eval_'))
        .toList();
    if (records.isEmpty) return 0;
    final total = records.fold<int>(0, (acc, e) => acc + e.score);
    return (total / records.length).round();
  }

  int patientDomainScore(PatientUser patient, String domain) {
    final records = patient.history
        .where(
          (r) => r.domain == domain && !r.exerciseId.startsWith('init_eval_'),
        )
        .toList();
    if (records.isEmpty) return 0;
    final total = records.fold<int>(0, (acc, e) => acc + e.score);
    return (total / records.length).round();
  }

  int patientCompletedSessions(PatientUser patient) => (patient.history
              .where(
                (record) => !record.exerciseId.startsWith('init_eval_'),
              )
              .length /
          6)
      .floor();

  DateTime? patientLastActivity(PatientUser patient) {
    if (patient.history.isEmpty) return null;
    return patient.history
        .map((e) => e.completedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  int patientAdherence(PatientUser patient) {
    final now = DateTime.now();
    final activeDays = <String>{};
    for (final record in patient.history) {
      final diff = now.difference(record.completedAt).inDays;
      if (diff >= 0 && diff < 7) {
        activeDays.add(
          '${record.completedAt.year}-${record.completedAt.month}-${record.completedAt.day}',
        );
      }
    }
    final scheduledDays = patient.schedule.values.where((v) => v).length;
    if (scheduledDays == 0) return activeDays.isEmpty ? 0 : 100;
    final percent = (activeDays.length / scheduledDays * 100).round();
    return percent > 100 ? 100 : percent;
  }

  int patientUnreadMessages(PatientUser patient) => patient.chatMessages
      .where((m) => m.isFromDoctor && !m.readByPatient)
      .length;

  int doctorUnreadMessages(PatientUser patient) => patient.chatMessages
      .where((m) => !m.isFromDoctor && !m.readByDoctor)
      .length;

  int get totalDoctorUnreadMessages =>
      patients.fold(0, (acc, p) => acc + doctorUnreadMessages(p));

  int get patientUnreadCount =>
      activeUser == null ? 0 : patientUnreadMessages(activeUser!);

  int get unreadNotificationsCount =>
      aiNotifications.where((item) => item['isRead'] != true).length;

  Future<void> markNotificationsRead() async {
    final patient = activeUser;
    if (patient == null) return;
    for (final item in patient.aiNotifications) {
      item['isRead'] = true;
    }
    await _saveData();
    notifyListeners();
    try {
      await PatientApi.instance.markPatientNotificationsRead();
    } catch (error) {
      debugPrint('Could not mark notifications as read on server: $error');
    }
  }

  String chatPreview(PatientUser patient) {
    if (patient.chatMessages.isEmpty) {
      return tr('لا توجد رسائل بعد', 'No messages yet');
    }
    return patient.chatMessages.last.text;
  }

  void sendMessage({
    required PatientUser patient,
    required bool fromDoctor,
    required String text,
  }) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;
    patient.chatMessages.add(
      ChatMessage(
        senderRole: fromDoctor ? 'doctor' : 'patient',
        senderName: fromDoctor
            ? (activeDoctor?.fullName ?? patient.doctorName)
            : patient.fullName,
        text: cleanText,
        sentAt: DateTime.now(),
        readByDoctor: fromDoctor,
        readByPatient: !fromDoctor,
      ),
    );
    _saveData();
    notifyListeners();
  }

  void markChatRead(PatientUser patient, {required bool asDoctor}) {
    var changed = false;
    for (final message in patient.chatMessages) {
      if (asDoctor && !message.isFromDoctor && !message.readByDoctor) {
        message.readByDoctor = true;
        changed = true;
      } else if (!asDoctor && message.isFromDoctor && !message.readByPatient) {
        message.readByPatient = true;
        changed = true;
      }
    }
    if (changed) {
      _saveData();
      notifyListeners();
    }
  }

  void assignExercise({
    required PatientUser patient,
    required String title,
    required String domain,
    required String instructions,
    required int targetRepetitions,
    DateTime? dueDate,
  }) {
    final doctorName = activeDoctor?.fullName ?? patient.doctorName;
    final now = DateTime.now();
    patient.doctorName = doctorName;
    patient.assignedExercises.insert(
      0,
      AssignedExercise(
        id: 'assigned_${now.millisecondsSinceEpoch}',
        title: title.trim(),
        domain: domain,
        instructions: instructions.trim(),
        targetRepetitions: targetRepetitions < 1 ? 1 : targetRepetitions,
        assignedAt: now,
        dueDate: dueDate,
        doctorName: doctorName,
      ),
    );
    patient.aiNotifications.insert(0, {
      'message': tr(
        'أضاف طبيبك تمريناً جديداً: $title',
        'Your doctor assigned a new exercise: $title',
      ),
      'time': now.toIso8601String(),
      'isAlert': false,
    });
    _saveData();
    notifyListeners();
  }

  void deleteAssignedExercise(PatientUser patient, String exerciseId) {
    patient.assignedExercises.removeWhere((e) => e.id == exerciseId);
    _saveData();
    notifyListeners();
  }

  bool completeAssignedExercise(PatientUser patient, String exerciseId) {
    AssignedExercise? exercise;
    for (final item in patient.assignedExercises) {
      if (item.id == exerciseId) {
        exercise = item;
        break;
      }
    }
    if (exercise == null || exercise.isCompleted) return false;

    exercise.completedRepetitions++;
    if (exercise.isCompleted) {
      patient.aiNotifications.insert(0, {
        'message': tr(
          'أكملت تمرين الطبيب: ${exercise.title}',
          'You completed the doctor exercise: ${exercise.title}',
        ),
        'time': DateTime.now().toIso8601String(),
        'isAlert': false,
      });
    }
    _saveData();
    notifyListeners();
    return true;
  }

  void addDoctorNote(PatientUser patient, String text) {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;
    patient.doctorNotes.insert(
      0,
      DoctorNote(
        text: cleanText,
        createdAt: DateTime.now(),
        doctorName: activeDoctor?.fullName ?? patient.doctorName,
      ),
    );
    _saveData();
    notifyListeners();
  }

  void updatePatientSchedule(PatientUser patient, Map<String, bool> schedule) {
    patient.schedule = Map<String, bool>.from(schedule);
    _saveData();
    notifyListeners();
  }

  void updateNextAppointment(PatientUser patient, String value) {
    patient.nextAppointment = value.trim();
    _saveData();
    notifyListeners();
  }

  Future<bool> updatePatientProfile({
    required String fullName,
    required String phone,
    required int age,
    required String gender,
    required String strokeDate,
    required String diagnosis,
    required String affectedSide,
    required String emergencyContact,
    required String address,
  }) async {
    final patient = activeUser;
    if (patient == null) return false;
    patient.fullName = fullName.trim();
    patient.phone = phone.trim();
    patient.age = age;
    patient.gender = gender;
    patient.strokeDate = strokeDate;
    patient.diagnosis = diagnosis.trim();
    patient.affectedSide = affectedSide;
    patient.emergencyContact = emergencyContact.trim();
    patient.address = address.trim();
    _saveData();
    notifyListeners();
    try {
      await PatientApi.instance.updatePatientProfile(
        patientCode: patient.patientCode,
        profile: {
          'fullName': patient.fullName,
          'phone': patient.phone,
          'age': patient.age > 0 ? patient.age : null,
          'gender': patient.gender,
          'strokeDate': patient.strokeDate,
          'diagnosis': patient.diagnosis,
          'affectedSide': patient.affectedSide,
          'emergencyContact': patient.emergencyContact,
          'address': patient.address,
        },
      );
      return true;
    } catch (error) {
      debugPrint('Patient profile sync failed: $error');
      return false;
    }
  }

  List<AssignedExercise> get assignedExercises =>
      activeUser?.assignedExercises ?? [];
  List<DoctorNote> get doctorNotes => activeUser?.doctorNotes ?? [];
  List<ChatMessage> get chatMessages => activeUser?.chatMessages ?? [];

  List<String> getAIRecommendations() {
    if (activeUser == null) return [];
    final practicedDomains = activeUser!.history
        .where(
          (record) =>
              !record.exerciseId.startsWith('init_eval_') &&
              activeUser!.assignedDomains.contains(record.domain),
        )
        .map((record) => record.domain)
        .toSet();
    final s = <String, int>{
      for (final domain in practicedDomains) domain: getDomainScore(domain),
    };
    if (s.isEmpty) return [];
    var sorted = s.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return sorted.take(2).map((e) => e.key).toList();
  }

  String get patientName => activeUser?.fullName ?? '';
  String get patientId => activeUser?.patientCode ?? '';
  int get userLevel => activeUser?.currentLevel ?? 1;
  List<ExerciseRecord> get exerciseHistory => activeUser?.history ?? [];
  Map<String, bool> get trainingDays => activeUser?.schedule ?? {};
  List<Map<String, dynamic>> get aiNotifications =>
      activeUser?.aiNotifications ?? [];
  List<String> get assignedDomains => activeUser?.assignedDomains ?? [];

  List<ExerciseRecord> get todayRecords {
    final now = DateTime.now();
    return activeUser?.history
            .where(
              (r) =>
                  r.completedAt.year == now.year &&
                  r.completedAt.month == now.month &&
                  r.completedAt.day == now.day &&
                  !r.exerciseId.startsWith('init_eval_'),
            )
            .toList() ??
        [];
  }

  int get completedExercisesCount =>
      activeUser?.history
          .where((record) => !record.exerciseId.startsWith('init_eval_'))
          .length ??
      0;
  int get completedSessionsCount => (completedExercisesCount / 6).floor();

  int getDomainScore(String d) {
    final r = activeUser?.history
            .where(
              (x) => x.domain == d && !x.exerciseId.startsWith('init_eval_'),
            )
            .toList() ??
        [];
    if (r.isNotEmpty)
      return (r.fold(0, (acc, val) => acc + val.score) / r.length).round();
    return activeUser?.baselineScores[d] ?? 0;
  }

  int get memoryScore => getDomainScore('الذاكرة');
  int get attentionScore => getDomainScore('الانتباه');
  int get reactionScore => getDomainScore('سرعة الاستجابة');
  int get problemSolvingScore => getDomainScore('حل المشكلات');
  int get visualScore => getDomainScore('الإدراك البصري');
  int get languageScore => getDomainScore('اللغة');

  int get totalPercentage {
    final attempts = activeUser?.history
            .where((record) => !record.exerciseId.startsWith('init_eval_'))
            .toList() ??
        [];
    if (attempts.isNotEmpty) {
      return (attempts.fold(0, (acc, val) => acc + val.score) / attempts.length)
          .round();
    }
    final baseline = activeUser?.baselineScores.values.toList() ?? [];
    if (baseline.isEmpty) return 0;
    return (baseline.fold<int>(0, (acc, value) => acc + value) /
            baseline.length)
        .round();
  }

  double get totalTimeSpentMinutes => completedExercisesCount == 0
      ? 0.0
      : activeUser!.history.fold(0.0, (acc, val) => acc + val.durationSeconds) /
          60.0;

  bool isDomainCompletedToday(String d) =>
      todayRecords.any((r) => r.domain == d);

  String tr(String ar, String en) => isArabic ? ar : en;

  String localizeExerciseName(String title) {
    if (isArabic) return title;
    const names = {
      'صيد الهدف': 'Target Hunt',
      'مطابقة الأشكال': 'Shape Matching',
      'إكمال النمط البصري': 'Complete the Visual Pattern',
      'مطابقة الوجوه والرموز': 'Match Faces and Symbols',
      'تذكر التسلسل': 'Remember the Sequence',
      'استجابة سريعة': 'Quick Reaction',
      'ترتيب الخطوات': 'Order the Steps',
      'المسار البصري': 'Visual Path',
      'تذكر التسلسل البصري': 'Remember the Visual Sequence',
      'تمرين مطابقة الكلمات بالصور': 'Match Words to Pictures',
      'تمرين تذكر أسماء الأشياء': 'Remembering Object Names',
      'تدريب سرعة الاستجابة': 'Reaction Speed Training',
    };
    return names[title.trim()] ?? title;
  }

  String localizeDomainName(String domain) {
    if (isArabic) return domain;
    const names = {
      'الذاكرة': 'Memory',
      'الانتباه': 'Attention',
      'سرعة الاستجابة': 'Reaction Speed',
      'حل المشكلات': 'Problem Solving',
      'الإدراك البصري': 'Visual Perception',
      'اللغة': 'Language',
    };
    return names[domain.trim()] ?? domain;
  }

  // ===================== بيانات تجريبية =====================

  Map<String, PatientUser> _seedDemoPatients() {
    final now = DateTime.now();
    final first = PatientUser(
      fullName: 'أحمد محمد',
      email: 'demo@patient.app',
      patientCode: 'P-1001',
      currentLevel: 2,
      assessmentStatus: 'reviewed',
      baselineScores: {
        'الذاكرة': 72,
        'الانتباه': 84,
        'سرعة الاستجابة': 65,
        'حل المشكلات': 70,
        'الإدراك البصري': 88,
      },
      baselineAssessedAt: now.subtract(const Duration(days: 30)),
      clinicianPlanNote: 'خطة تجريبية للعرض.',
      phone: '0599123456',
      age: 58,
      gender: 'ذكر',
      strokeDate: '2025/08/10',
      diagnosis: 'جلطة دماغية إقفارية',
      affectedSide: 'الجانب الأيسر',
      emergencyContact: 'سارة محمد - 0598765432',
      address: 'غزة - الرمال',
      nextAppointment: '2026/12/10 10:00',
      doctorName: 'د. سارة العلي',
      schedule: {
        'الأحد': true,
        'الإثنين': true,
        'الثلاثاء': false,
        'الأربعاء': true,
        'الخميس': false,
        'الجمعة': false,
        'السبت': false,
      },
      assignedDomains: List<String>.from(cognitiveDomains),
      history: [
        ExerciseRecord(
          exerciseId: 'demo_1',
          domain: 'الذاكرة',
          level: 2,
          score: 78,
          durationSeconds: 62,
          completedAt: now.subtract(const Duration(days: 1, hours: 2)),
        ),
        ExerciseRecord(
          exerciseId: 'demo_2',
          domain: 'الانتباه',
          level: 2,
          score: 85,
          durationSeconds: 54,
          completedAt: now.subtract(const Duration(days: 1, hours: 1)),
        ),
        ExerciseRecord(
          exerciseId: 'demo_3',
          domain: 'سرعة الاستجابة',
          level: 2,
          score: 71,
          durationSeconds: 43,
          completedAt: now.subtract(const Duration(days: 2)),
        ),
        ExerciseRecord(
          exerciseId: 'demo_4',
          domain: 'حل المشكلات',
          level: 2,
          score: 66,
          durationSeconds: 88,
          completedAt: now.subtract(const Duration(days: 3)),
        ),
        ExerciseRecord(
          exerciseId: 'demo_5',
          domain: 'الإدراك البصري',
          level: 2,
          score: 90,
          durationSeconds: 57,
          completedAt: now.subtract(const Duration(days: 4)),
        ),
        ExerciseRecord(
          exerciseId: 'demo_6',
          domain: 'اللغة',
          level: 2,
          score: 74,
          durationSeconds: 70,
          completedAt: now.subtract(const Duration(days: 5)),
        ),
      ],
      assignedExercises: [
        AssignedExercise(
          id: 'demo_ex_1',
          title: 'تمرين تذكر أسماء الأشياء',
          domain: 'الذاكرة',
          instructions: 'شاهد الصور لمدة 5 ثوانٍ ثم اختر الصور التي تذكرتها.',
          targetRepetitions: 3,
          completedRepetitions: 1,
          assignedAt: now.subtract(const Duration(days: 2)),
          dueDate: now.add(const Duration(days: 3)),
          doctorName: 'د. سارة العلي',
        ),
        AssignedExercise(
          id: 'demo_ex_2',
          title: 'تدريب سرعة الاستجابة',
          domain: 'سرعة الاستجابة',
          instructions: 'اضغط فور تحول الدائرة إلى اللون الأخضر.',
          targetRepetitions: 2,
          completedRepetitions: 0,
          assignedAt: now.subtract(const Duration(days: 1)),
          dueDate: now.add(const Duration(days: 5)),
          doctorName: 'د. سارة العلي',
        ),
      ],
      doctorNotes: [
        DoctorNote(
          text: 'تحسن واضح في الانتباه، ننصح بالاستمرار على نفس مستوى الذاكرة.',
          createdAt: now.subtract(const Duration(days: 2)),
          doctorName: 'د. سارة العلي',
        ),
      ],
      chatMessages: [
        ChatMessage(
          senderRole: 'doctor',
          senderName: 'د. سارة العلي',
          text: 'صباح الخير أحمد، كيف كان أداؤك في تمارين هذا الأسبوع؟',
          sentAt: now.subtract(const Duration(days: 1, hours: 5)),
          readByDoctor: true,
          readByPatient: true,
        ),
        ChatMessage(
          senderRole: 'patient',
          senderName: 'أحمد محمد',
          text: 'الحمد لله، التمارين كانت جيدة لكن تمرين الذاكرة صعب قليلاً.',
          sentAt: now.subtract(const Duration(days: 1, hours: 4)),
          readByDoctor: false,
          readByPatient: true,
        ),
      ],
      aiNotifications: [
        {
          'message': 'تم تعيين تمرين جديد من طبيبك: تمرين تذكر أسماء الأشياء',
          'time': now.subtract(const Duration(days: 2)).toIso8601String(),
          'isAlert': false,
        },
      ],
    );

    final second = PatientUser(
      fullName: 'سمر خالد',
      email: 'samar@patient.app',
      patientCode: 'P-1002',
      currentLevel: 1,
      assessmentStatus: 'reviewed',
      baselineScores: {
        'الذاكرة': 58,
        'الانتباه': 62,
        'سرعة الاستجابة': 55,
        'حل المشكلات': 67,
        'الإدراك البصري': 71,
      },
      baselineAssessedAt: now.subtract(const Duration(days: 21)),
      phone: '0599555666',
      age: 49,
      gender: 'أنثى',
      strokeDate: '2025/11/02',
      diagnosis: 'جلطة دماغية',
      affectedSide: 'الجانب الأيمن',
      emergencyContact: 'محمد خالد - 0599777888',
      address: 'غزة - النصر',
      nextAppointment: '2026/12/12 09:30',
      doctorName: 'د. سارة العلي',
      schedule: {
        'الأحد': true,
        'الإثنين': false,
        'الثلاثاء': true,
        'الأربعاء': false,
        'الخميس': true,
        'الجمعة': false,
        'السبت': false,
      },
      assignedDomains: List<String>.from(cognitiveDomains),
      history: [
        ExerciseRecord(
          exerciseId: 'samar_1',
          domain: 'الذاكرة',
          level: 1,
          score: 60,
          durationSeconds: 72,
          completedAt: now.subtract(const Duration(days: 2)),
        ),
        ExerciseRecord(
          exerciseId: 'samar_2',
          domain: 'اللغة',
          level: 1,
          score: 55,
          durationSeconds: 80,
          completedAt: now.subtract(const Duration(days: 3)),
        ),
      ],
      assignedExercises: [
        AssignedExercise(
          id: 'samar_ex_1',
          title: 'تمرين مطابقة الكلمات بالصور',
          domain: 'اللغة',
          instructions: 'اختر الصورة الصحيحة التي تعبر عن الكلمة الظاهرة.',
          targetRepetitions: 2,
          completedRepetitions: 0,
          assignedAt: now.subtract(const Duration(days: 1)),
          dueDate: now.add(const Duration(days: 6)),
          doctorName: 'د. سارة العلي',
        ),
      ],
      chatMessages: [
        ChatMessage(
          senderRole: 'patient',
          senderName: 'سمر خالد',
          text: 'دكتورة، هل يمكن تخفيف عدد التمارين هذا الأسبوع؟',
          sentAt: now.subtract(const Duration(hours: 6)),
          readByDoctor: false,
          readByPatient: true,
        ),
      ],
    );

    return {first.email: first, second.email: second};
  }
}
