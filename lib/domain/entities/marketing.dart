import '../../core/utils/json_converters.dart';

class AdCampaign {
  const AdCampaign({
    required this.id,
    required this.name,
    required this.startedAt,
    this.spend = 0,
    this.clicks = 0,
    this.notes = '',
    this.active = true,
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final double spend;
  final int clicks;
  final String notes;
  final bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startedAt': dateToJson(startedAt),
        'spend': spend,
        'clicks': clicks,
        'notes': notes,
        'active': active,
      };

  factory AdCampaign.fromJson(Map<String, dynamic> json) => AdCampaign(
        id: asString(json['id']),
        name: asString(json['name']),
        startedAt: parseDate(json['startedAt']),
        spend: asDouble(json['spend']),
        clicks: asInt(json['clicks']),
        notes: asString(json['notes']),
        active: asBool(json['active'], true),
      );
}

class AdLead {
  const AdLead({
    required this.id,
    required this.campaignId,
    required this.name,
    required this.phone,
    required this.createdAt,
    this.customerId,
    this.converted = false,
  });

  final String id;
  final String campaignId;
  final String name;
  final String phone;
  final DateTime createdAt;
  final String? customerId;
  final bool converted;

  AdLead copyWith({bool? converted, String? customerId}) {
    return AdLead(
      id: id,
      campaignId: campaignId,
      name: name,
      phone: phone,
      createdAt: createdAt,
      customerId: customerId ?? this.customerId,
      converted: converted ?? this.converted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'campaignId': campaignId,
        'name': name,
        'phone': phone,
        'createdAt': dateToJson(createdAt),
        'customerId': customerId,
        'converted': converted,
      };

  factory AdLead.fromJson(Map<String, dynamic> json) => AdLead(
        id: asString(json['id']),
        campaignId: asString(json['campaignId']),
        name: asString(json['name']),
        phone: asString(json['phone']),
        createdAt: parseDate(json['createdAt']),
        customerId: json['customerId'] as String?,
        converted: asBool(json['converted']),
      );
}
