
class KeluargaGroup {
  const KeluargaGroup({
    required this.id,
    required this.code,
    required this.name,
    required this.groupCheckinPath,
    required this.groupCheckinUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final String groupCheckinPath;
  final String groupCheckinUrl;
  final String createdAt;
  final String updatedAt;

  factory KeluargaGroup.fromJson(Map<String, dynamic> json) {
    return KeluargaGroup(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      groupCheckinPath: json['groupCheckinPath'] as String,
      groupCheckinUrl: json['groupCheckinUrl'] as String,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
    );
  }
}

class KeluargaGroupSummary {
  const KeluargaGroupSummary({
    required this.total,
    required this.aman,
    required this.evakuasi,
    required this.butuhBantuan,
    required this.belumLapor,
  });

  final int total;
  final int aman;
  final int evakuasi;
  final int butuhBantuan;
  final int belumLapor;

  factory KeluargaGroupSummary.fromJson(Map<String, dynamic> json) {
    return KeluargaGroupSummary(
      total: json['total'] as int,
      aman: json['aman'] as int,
      evakuasi: json['evakuasi'] as int,
      butuhBantuan: json['butuhBantuan'] as int,
      belumLapor: json['belumLapor'] as int,
    );
  }
}
