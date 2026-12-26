import '../../core/utils/json_converters.dart';
import 'commerce.dart';

class Offer {
  const Offer({
    required this.id,
    required this.code,
    required this.title,
    required this.percentOff,
    this.active = true,
  });

  final String id;
  final String code;
  final String title;
  final double percentOff;
  final bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'title': title,
        'percentOff': percentOff,
        'active': active,
      };

  factory Offer.fromJson(Map<String, dynamic> json) => Offer(
        id: asString(json['id']),
        code: asString(json['code']),
        title: asString(json['title']),
        percentOff: asDouble(json['percentOff']),
        active: asBool(json['active'], true),
      );
}

class HeldBill {
  const HeldBill({
    required this.id,
    required this.createdAt,
    required this.staffId,
    required this.lines,
    this.customerId,
    this.discount = 0,
    this.notes = '',
  });

  final String id;
  final DateTime createdAt;
  final String staffId;
  final List<SaleLine> lines;
  final String? customerId;
  final double discount;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': dateToJson(createdAt),
        'staffId': staffId,
        'lines': lines.map((e) => e.toJson()).toList(),
        'customerId': customerId,
        'discount': discount,
        'notes': notes,
      };

  factory HeldBill.fromJson(Map<String, dynamic> json) => HeldBill(
        id: asString(json['id']),
        createdAt: parseDate(json['createdAt']),
        staffId: asString(json['staffId']),
        lines: asMapList(json['lines']).map(SaleLine.fromJson).toList(),
        customerId: json['customerId'] as String?,
        discount: asDouble(json['discount']),
        notes: asString(json['notes']),
      );
}

class LoyaltyEntry {
  const LoyaltyEntry({
    required this.id,
    required this.customerId,
    required this.points,
    required this.at,
    required this.reason,
  });

  final String id;
  final String customerId;
  final int points;
  final DateTime at;
  final String reason;

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'points': points,
        'at': dateToJson(at),
        'reason': reason,
      };

  factory LoyaltyEntry.fromJson(Map<String, dynamic> json) => LoyaltyEntry(
        id: asString(json['id']),
        customerId: asString(json['customerId']),
        points: asInt(json['points']),
        at: parseDate(json['at']),
        reason: asString(json['reason']),
      );
}

class FollowUpItem {
  const FollowUpItem({
    required this.id,
    required this.customerId,
    required this.title,
    required this.detail,
    required this.kind,
    this.phone = '',
    this.amount = 0,
  });

  final String id;
  final String customerId;
  final String title;
  final String detail;
  final String kind;
  final String phone;
  final double amount;
}

extension OfferX on Offer {
  double discountFor(double subtotal) => (subtotal * percentOff / 100);
}
