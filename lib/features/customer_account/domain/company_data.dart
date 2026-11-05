import 'package:flutter/foundation.dart';

@immutable
class CompanyData {
  const CompanyData({
    required this.legalName,
    required this.tradeName,
    required this.registrationStatus,
  });

  final String legalName;
  final String? tradeName;
  final String registrationStatus;
}
