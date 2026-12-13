/// A BRUM bank account the admin manages in the admin panel
/// (`payment_accounts/{id}`).
class PaymentAccount {
  const PaymentAccount({
    required this.id,
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    this.branch = '',
    this.qrImageUrl = '',
    this.sortOrder = 0,
  });

  factory PaymentAccount.fromDoc(String id, Map<String, dynamic> data) {
    String text(String key) => (data[key] as String?)?.trim() ?? '';
    return PaymentAccount(
      id: id,
      bankName: text('bankName'),
      accountName: text('accountName'),
      accountNumber: text('accountNumber'),
      branch: text('branch'),
      qrImageUrl: text('qrImageUrl'),
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String bankName;
  final String accountName;
  final String accountNumber;
  final String branch;
  final String qrImageUrl;
  final int sortOrder;
}
