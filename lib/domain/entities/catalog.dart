import '../../core/utils/json_converters.dart';
import 'enums.dart';

class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.category,
    required this.cost,
    required this.price,
    required this.stock,
    required this.reorderPoint,
    this.model = '',
    this.color = '',
    this.size = '',
    this.material = '',
    this.gender = '',
    this.lensDesign,
    this.index = 0,
    this.coating = '',
    this.tint = '',
    this.powerMin = 0,
    this.powerMax = 0,
    this.baseCurve = 0,
    this.diameter = 0,
    this.replacement = '',
    this.supplierId = '',
    this.location = 'Showcase',
    this.expiryDate,
    this.active = true,
    this.sphere = 0,
    this.cylinder = 0,
  });

  final String id;
  final String sku;
  final String barcode;
  final String name;
  final String brand;
  final ProductCategory category;
  final double cost;
  final double price;
  final int stock;
  final int reorderPoint;
  final String model;
  final String color;
  final String size;
  final String material;
  final String gender;
  final LensDesign? lensDesign;
  final double index;
  final String coating;
  final String tint;
  final double powerMin;
  final double powerMax;
  final double baseCurve;
  final double diameter;
  final String replacement;
  final String supplierId;
  final String location;
  final DateTime? expiryDate;
  final bool active;
  final double sphere;
  final double cylinder;

  bool get isPowerBlank =>
      category == ProductCategory.lens && (sphere != 0 || cylinder != 0);

  bool get isLowStock => stock <= reorderPoint;
  bool get tracksStock => category != ProductCategory.service;
  double get margin => price == 0 ? 0 : ((price - cost) / price) * 100;

  bool matchesPower(double sphere) {
    if (category != ProductCategory.lens &&
        category != ProductCategory.contactLens) {
      return true;
    }
    if (powerMin == 0 && powerMax == 0) return true;
    return sphere >= powerMin && sphere <= powerMax;
  }

  Product copyWith({
    String? name,
    double? cost,
    double? price,
    int? stock,
    int? reorderPoint,
    String? location,
    bool? active,
  }) {
    return Product(
      id: id,
      sku: sku,
      barcode: barcode,
      name: name ?? this.name,
      brand: brand,
      category: category,
      cost: cost ?? this.cost,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      reorderPoint: reorderPoint ?? this.reorderPoint,
      model: model,
      color: color,
      size: size,
      material: material,
      gender: gender,
      lensDesign: lensDesign,
      index: index,
      coating: coating,
      tint: tint,
      powerMin: powerMin,
      powerMax: powerMax,
      baseCurve: baseCurve,
      diameter: diameter,
      replacement: replacement,
      supplierId: supplierId,
      location: location ?? this.location,
      expiryDate: expiryDate,
      active: active ?? this.active,
      sphere: sphere,
      cylinder: cylinder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sku': sku,
        'barcode': barcode,
        'name': name,
        'brand': brand,
        'category': category.name,
        'cost': cost,
        'price': price,
        'stock': stock,
        'reorderPoint': reorderPoint,
        'model': model,
        'color': color,
        'size': size,
        'material': material,
        'gender': gender,
        'lensDesign': lensDesign?.name,
        'index': index,
        'coating': coating,
        'tint': tint,
        'powerMin': powerMin,
        'powerMax': powerMax,
        'baseCurve': baseCurve,
        'diameter': diameter,
        'replacement': replacement,
        'supplierId': supplierId,
        'location': location,
        'expiryDate': dateToJsonOrNull(expiryDate),
        'active': active,
        'sphere': sphere,
        'cylinder': cylinder,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: asString(json['id']),
        sku: asString(json['sku']),
        barcode: asString(json['barcode']),
        name: asString(json['name']),
        brand: asString(json['brand']),
        category: enumByName(
          ProductCategory.values,
          json['category'],
          ProductCategory.accessory,
        ),
        cost: asDouble(json['cost']),
        price: asDouble(json['price']),
        stock: asInt(json['stock']),
        reorderPoint: asInt(json['reorderPoint']),
        model: asString(json['model']),
        color: asString(json['color']),
        size: asString(json['size']),
        material: asString(json['material']),
        gender: asString(json['gender']),
        lensDesign: json['lensDesign'] == null
            ? null
            : enumByName(
                LensDesign.values,
                json['lensDesign'],
                LensDesign.singleVision,
              ),
        index: asDouble(json['index']),
        coating: asString(json['coating']),
        tint: asString(json['tint']),
        powerMin: asDouble(json['powerMin']),
        powerMax: asDouble(json['powerMax']),
        baseCurve: asDouble(json['baseCurve']),
        diameter: asDouble(json['diameter']),
        replacement: asString(json['replacement']),
        supplierId: asString(json['supplierId']),
        location: asString(json['location'], 'Showcase'),
        expiryDate: parseDateOrNull(json['expiryDate']),
        active: asBool(json['active'], true),
        sphere: asDouble(json['sphere']),
        cylinder: asDouble(json['cylinder']),
      );
}

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.notes = '',
  });

  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
      };

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: asString(json['id']),
        name: asString(json['name']),
        phone: asString(json['phone']),
        email: asString(json['email']),
        address: asString(json['address']),
        notes: asString(json['notes']),
      );
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.reason,
    required this.at,
    required this.staffId,
    this.reference = '',
    this.note = '',
  });

  final String id;
  final String productId;
  final int quantity;
  final StockReason reason;
  final DateTime at;
  final String staffId;
  final String reference;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'quantity': quantity,
        'reason': reason.name,
        'at': dateToJson(at),
        'staffId': staffId,
        'reference': reference,
        'note': note,
      };

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
        id: asString(json['id']),
        productId: asString(json['productId']),
        quantity: asInt(json['quantity']),
        reason: enumByName(StockReason.values, json['reason'], StockReason.adjustment),
        at: parseDate(json['at']),
        staffId: asString(json['staffId']),
        reference: asString(json['reference']),
        note: asString(json['note']),
      );
}
