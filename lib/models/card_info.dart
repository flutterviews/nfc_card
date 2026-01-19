class CardInfo {
  final String id;
  final String cardNumber;
  final String cardHolder;
  final String expiryDate;
  final String cardType;
  final DateTime scannedAt;

  CardInfo({
    required this.id,
    required this.cardNumber,
    required this.cardHolder,
    required this.expiryDate,
    required this.cardType,
    required this.scannedAt,
  });

  factory CardInfo.fromJson(Map<String, dynamic> json) => CardInfo(
    id: json['id'] as String,
    cardNumber: json['cardNumber'] as String,
    cardHolder: json['cardHolder'] as String,
    expiryDate: json['expiryDate'] as String,
    cardType: json['cardType'] as String,
    scannedAt: DateTime.parse(json['scannedAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'cardNumber': cardNumber,
    'cardHolder': cardHolder,
    'expiryDate': expiryDate,
    'cardType': cardType,
    'scannedAt': scannedAt.toIso8601String(),
  };

  CardInfo copyWith({
    String? id,
    String? cardNumber,
    String? cardHolder,
    String? expiryDate,
    String? cardType,
    DateTime? scannedAt,
  }) => CardInfo(
    id: id ?? this.id,
    cardNumber: cardNumber ?? this.cardNumber,
    cardHolder: cardHolder ?? this.cardHolder,
    expiryDate: expiryDate ?? this.expiryDate,
    cardType: cardType ?? this.cardType,
    scannedAt: scannedAt ?? this.scannedAt,
  );

  String get maskedCardNumber {
    if (cardNumber.length < 4) return cardNumber;
    final lastFour = cardNumber.substring(cardNumber.length - 4);
    return '**** **** **** $lastFour';
  }
}
