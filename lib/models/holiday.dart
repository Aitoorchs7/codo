// Un festivo de Nager.Date: {"date":"2026-12-25","localName":"Navidad","global":true,...}
class Holiday {
  final DateTime date;
  final String name;
  final bool national; // global = true: festivo en toda España

  const Holiday({required this.date, required this.name, required this.national});

  factory Holiday.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'];
    final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
    final name = json['localName'];
    if (date == null || name is! String) {
      throw const FormatException('Festivo incompleto');
    }
    return Holiday(date: date, name: name, national: json['global'] == true);
  }
}