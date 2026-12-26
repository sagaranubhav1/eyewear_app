import '../../domain/entities/catalog.dart';
import '../../domain/entities/people.dart';

class ShopLookups {
  const ShopLookups._();

  static String customerName(List<Customer> customers, String? id, {String fallback = 'Walk-in'}) {
    if (id == null) return fallback;
    for (final customer in customers) {
      if (customer.id == id) return customer.name;
    }
    return fallback;
  }

  static String supplierName(List<Supplier> suppliers, String id, {String fallback = 'Supplier'}) {
    for (final supplier in suppliers) {
      if (supplier.id == id) return supplier.name;
    }
    return fallback;
  }

  static String staffName(List<StaffMember> staff, String? id, {String fallback = 'Staff'}) {
    if (id == null) return fallback;
    for (final member in staff) {
      if (member.id == id) return member.name;
    }
    return fallback;
  }

  static Customer? customer(List<Customer> customers, String? id) {
    if (id == null) return null;
    for (final customer in customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }
}
