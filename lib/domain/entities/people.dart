import '../../core/utils/json_converters.dart';
import 'enums.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.pin,
    this.phone = '',
    this.email = '',
    this.active = true,
  });

  final String id;
  final String name;
  final StaffRole role;
  final String pin;
  final String phone;
  final String email;
  final bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'pin': pin,
        'phone': phone,
        'email': email,
        'active': active,
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: asString(json['id']),
        name: asString(json['name']),
        role: enumByName(StaffRole.values, json['role'], StaffRole.dispenser),
        pin: asString(json['pin']),
        phone: asString(json['phone']),
        email: asString(json['email']),
        active: asBool(json['active'], true),
      );
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.createdAt,
    this.email = '',
    this.dateOfBirth,
    this.gender = '',
    this.address = '',
    this.notes = '',
    this.tags = const [],
    this.recallAt,
    this.loyaltyPoints = 0,
    this.faceWidthMm = 0,
    this.scannedPd = 0,
    this.faceShape = '',
    this.frameSize = '',
    this.faceScannedAt,
  });

  final String id;
  final String name;
  final String phone;
  final DateTime createdAt;
  final String email;
  final DateTime? dateOfBirth;
  final String gender;
  final String address;
  final String notes;
  final List<String> tags;
  final DateTime? recallAt;
  final int loyaltyPoints;
  final double faceWidthMm;
  final double scannedPd;
  final String faceShape;
  final String frameSize;
  final DateTime? faceScannedAt;

  bool get hasFaceScan => faceWidthMm > 0 && frameSize.isNotEmpty;

  int? get age {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    var years = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      years--;
    }
    return years;
  }

  bool get recallDue =>
      recallAt != null && !recallAt!.isAfter(DateTime.now());

  Customer copyWith({
    String? name,
    String? phone,
    String? email,
    DateTime? dateOfBirth,
    String? gender,
    String? address,
    String? notes,
    List<String>? tags,
    DateTime? recallAt,
    int? loyaltyPoints,
    double? faceWidthMm,
    double? scannedPd,
    String? faceShape,
    String? frameSize,
    DateTime? faceScannedAt,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      createdAt: createdAt,
      email: email ?? this.email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      tags: tags ?? this.tags,
      recallAt: recallAt ?? this.recallAt,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      faceWidthMm: faceWidthMm ?? this.faceWidthMm,
      scannedPd: scannedPd ?? this.scannedPd,
      faceShape: faceShape ?? this.faceShape,
      frameSize: frameSize ?? this.frameSize,
      faceScannedAt: faceScannedAt ?? this.faceScannedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'createdAt': dateToJson(createdAt),
        'email': email,
        'dateOfBirth': dateToJsonOrNull(dateOfBirth),
        'gender': gender,
        'address': address,
        'notes': notes,
        'tags': tags,
        'recallAt': dateToJsonOrNull(recallAt),
        'loyaltyPoints': loyaltyPoints,
        'faceWidthMm': faceWidthMm,
        'scannedPd': scannedPd,
        'faceShape': faceShape,
        'frameSize': frameSize,
        'faceScannedAt': dateToJsonOrNull(faceScannedAt),
      };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: asString(json['id']),
        name: asString(json['name']),
        phone: asString(json['phone']),
        createdAt: parseDate(json['createdAt']),
        email: asString(json['email']),
        dateOfBirth: parseDateOrNull(json['dateOfBirth']),
        gender: asString(json['gender']),
        address: asString(json['address']),
        notes: asString(json['notes']),
        tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
        recallAt: parseDateOrNull(json['recallAt']),
        loyaltyPoints: asInt(json['loyaltyPoints']),
        faceWidthMm: asDouble(json['faceWidthMm']),
        scannedPd: asDouble(json['scannedPd']),
        faceShape: asString(json['faceShape']),
        frameSize: asString(json['frameSize']),
        faceScannedAt: parseDateOrNull(json['faceScannedAt']),
      );
}
