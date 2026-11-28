/// A salon staff member (a row of the `staff_members` table). The owner adds a person who has
/// registered in the app; that person then gets the Staff panel.
class StaffMember {
  final String id;
  final String userId; // their login (profile) id, used to open a chat with them
  final String name;
  final String email;
  final String phone;
  final String specialty;
  final bool isActive;

  const StaffMember({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    required this.isActive,
  });

  factory StaffMember.fromMap(Map<String, dynamic> m) => StaffMember(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        email: (m['email'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        specialty: (m['specialty'] as String?) ?? '',
        isActive: (m['is_active'] as bool?) ?? true,
      );
}
