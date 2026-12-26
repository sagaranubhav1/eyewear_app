import 'package:eyewear_app/core/access/role_access.dart';
import 'package:eyewear_app/domain/entities/enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('technicians cannot open finance screens', () {
    expect(RoleAccess.canOpen(StaffRole.technician, '/billing'), isFalse);
    expect(RoleAccess.canOpen(StaffRole.technician, '/lab'), isTrue);
    expect(RoleAccess.canOpen(StaffRole.owner, '/settings'), isTrue);
    expect(RoleAccess.canOpen(StaffRole.dispenser, '/pos'), isTrue);
    expect(RoleAccess.canOpen(StaffRole.optometrist, '/pos'), isFalse);
    expect(RoleAccess.canOpen(StaffRole.dispenser, '/face-size'), isTrue);
    expect(RoleAccess.canOpen(StaffRole.technician, '/face-size'), isFalse);
  });
}
