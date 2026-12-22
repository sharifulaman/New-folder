import 'dart:convert';

import 'package:flutter/services.dart';

enum BankKind { bank, wallet, islamicBank }

class Bank {
  const Bank({
    required this.id,
    required this.name,
    required this.kind,
    required this.letters,
    required this.badgeColor,
    required this.logo,
    required this.senderHints,
  });

  final String id;
  final String name;
  final BankKind kind;
  final String letters;
  final Color badgeColor;
  final String? logo;
  final List<String> senderHints;

  bool get isWallet => kind == BankKind.wallet;

  factory Bank.fromJson(Map<String, dynamic> j) => Bank(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: switch (j['kind']) {
          'wallet' => BankKind.wallet,
          'islamic_bank' => BankKind.islamicBank,
          _ => BankKind.bank,
        },
        letters: j['letters'] as String,
        badgeColor: Color(int.parse((j['badgeColor'] as String).substring(1), radix: 16) | 0xFF000000),
        logo: j['logo'] as String?,
        senderHints: List<String>.from(j['smsSenderHints'] as List),
      );
}

Future<List<Bank>> loadBanks() async {
  final text = await rootBundle.loadString('assets/banks.json');
  return (jsonDecode(text) as List).map((e) => Bank.fromJson(e as Map<String, dynamic>)).toList();
}
