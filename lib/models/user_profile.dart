// Профиль зарегистрированного пользователя.
// Хранится в таблице user_profiles, связан с auth.users по id.
class UserProfile {
  final String id;
  final String fullName;
  final String phone;
  final String address;
  final double cashbackBalance; // накопленный кешбек в сомах

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.address,
    required this.cashbackBalance,
  });

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        id: m['id'] as String,
        fullName: m['full_name'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        address: m['address'] as String? ?? '',
        cashbackBalance: (m['cashback_balance'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'full_name': fullName,
        'phone': phone,
        'address': address,
        'cashback_balance': cashbackBalance,
      };

  UserProfile copyWith({String? fullName, String? phone, String? address, double? cashbackBalance}) =>
      UserProfile(
        id: id,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        cashbackBalance: cashbackBalance ?? this.cashbackBalance,
      );
}
