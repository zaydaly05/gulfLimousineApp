/// One recipient's gifted rentals and their value, this month, this year
/// and in all.
class GiftPersonTotal {
  GiftPersonTotal({
    required this.key,
    required this.name,
    required this.phone,
    required this.email,
  });

  final String key;
  final String name;
  final String phone;
  final String email;
  int monthCount = 0;
  int yearCount = 0;
  int allCount = 0;
  double monthTotal = 0;
  double yearTotal = 0;
  double allTotal = 0;
}
