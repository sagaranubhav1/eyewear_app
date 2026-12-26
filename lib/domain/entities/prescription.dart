import '../../core/utils/json_converters.dart';
import 'enums.dart';

class EyeRx {
  const EyeRx({
    this.sphere = 0,
    this.cylinder = 0,
    this.axis = 0,
    this.add = 0,
    this.visualAcuity = '',
    this.pd = 0,
    this.nearPd = 0,
    this.height = 0,
    this.prismH = 0,
    this.prismHBase = '',
    this.prismV = 0,
    this.prismVBase = '',
    this.baseCurve = 0,
    this.diameter = 0,
  });

  final double sphere;
  final double cylinder;
  final int axis;
  final double add;
  final String visualAcuity;
  final double pd;
  final double nearPd;
  final double height;
  final double prismH;
  final String prismHBase;
  final double prismV;
  final String prismVBase;
  final double baseCurve;
  final double diameter;

  bool get hasCylinder => cylinder != 0;
  bool get hasAdd => add != 0;
  bool get hasPrism => prismH != 0 || prismV != 0;

  EyeRx copyWith({
    double? sphere,
    double? cylinder,
    int? axis,
    double? add,
    String? visualAcuity,
    double? pd,
    double? nearPd,
    double? height,
    double? prismH,
    String? prismHBase,
    double? prismV,
    String? prismVBase,
    double? baseCurve,
    double? diameter,
  }) {
    return EyeRx(
      sphere: sphere ?? this.sphere,
      cylinder: cylinder ?? this.cylinder,
      axis: axis ?? this.axis,
      add: add ?? this.add,
      visualAcuity: visualAcuity ?? this.visualAcuity,
      pd: pd ?? this.pd,
      nearPd: nearPd ?? this.nearPd,
      height: height ?? this.height,
      prismH: prismH ?? this.prismH,
      prismHBase: prismHBase ?? this.prismHBase,
      prismV: prismV ?? this.prismV,
      prismVBase: prismVBase ?? this.prismVBase,
      baseCurve: baseCurve ?? this.baseCurve,
      diameter: diameter ?? this.diameter,
    );
  }

  Map<String, dynamic> toJson() => {
        'sphere': sphere,
        'cylinder': cylinder,
        'axis': axis,
        'add': add,
        'visualAcuity': visualAcuity,
        'pd': pd,
        'nearPd': nearPd,
        'height': height,
        'prismH': prismH,
        'prismHBase': prismHBase,
        'prismV': prismV,
        'prismVBase': prismVBase,
        'baseCurve': baseCurve,
        'diameter': diameter,
      };

  factory EyeRx.fromJson(Map<String, dynamic> json) => EyeRx(
        sphere: asDouble(json['sphere']),
        cylinder: asDouble(json['cylinder']),
        axis: asInt(json['axis']),
        add: asDouble(json['add']),
        visualAcuity: asString(json['visualAcuity']),
        pd: asDouble(json['pd']),
        nearPd: asDouble(json['nearPd']),
        height: asDouble(json['height']),
        prismH: asDouble(json['prismH']),
        prismHBase: asString(json['prismHBase']),
        prismV: asDouble(json['prismV']),
        prismVBase: asString(json['prismVBase']),
        baseCurve: asDouble(json['baseCurve']),
        diameter: asDouble(json['diameter']),
      );

  String get compact {
    final sph = _signed(sphere);
    if (!hasCylinder) return sph;
    return '$sph / ${_signed(cylinder)} x $axis';
  }

  static String _signed(double value) {
    final formatted = value.abs().toStringAsFixed(2);
    if (value > 0) return '+$formatted';
    if (value < 0) return '-$formatted';
    return formatted;
  }
}

class Prescription {
  const Prescription({
    required this.id,
    required this.customerId,
    required this.type,
    required this.examinedAt,
    required this.doctorName,
    required this.right,
    required this.left,
    this.binocularPd = 0,
    this.notes = '',
    this.expiresAt,
    this.contactBrand = '',
    this.replacement = '',
  });

  final String id;
  final String customerId;
  final PrescriptionType type;
  final DateTime examinedAt;
  final String doctorName;
  final EyeRx right;
  final EyeRx left;
  final double binocularPd;
  final String notes;
  final DateTime? expiresAt;
  final String contactBrand;
  final String replacement;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  Prescription copyWith({
    String? notes,
    DateTime? expiresAt,
  }) {
    return Prescription(
      id: id,
      customerId: customerId,
      type: type,
      examinedAt: examinedAt,
      doctorName: doctorName,
      right: right,
      left: left,
      binocularPd: binocularPd,
      notes: notes ?? this.notes,
      expiresAt: expiresAt ?? this.expiresAt,
      contactBrand: contactBrand,
      replacement: replacement,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'type': type.name,
        'examinedAt': dateToJson(examinedAt),
        'doctorName': doctorName,
        'right': right.toJson(),
        'left': left.toJson(),
        'binocularPd': binocularPd,
        'notes': notes,
        'expiresAt': dateToJsonOrNull(expiresAt),
        'contactBrand': contactBrand,
        'replacement': replacement,
      };

  factory Prescription.fromJson(Map<String, dynamic> json) => Prescription(
        id: asString(json['id']),
        customerId: asString(json['customerId']),
        type: enumByName(
          PrescriptionType.values,
          json['type'],
          PrescriptionType.spectacle,
        ),
        examinedAt: parseDate(json['examinedAt']),
        doctorName: asString(json['doctorName']),
        right: EyeRx.fromJson(Map<String, dynamic>.from(json['right'] as Map? ?? {})),
        left: EyeRx.fromJson(Map<String, dynamic>.from(json['left'] as Map? ?? {})),
        binocularPd: asDouble(json['binocularPd']),
        notes: asString(json['notes']),
        expiresAt: parseDateOrNull(json['expiresAt']),
        contactBrand: asString(json['contactBrand']),
        replacement: asString(json['replacement']),
      );
}
