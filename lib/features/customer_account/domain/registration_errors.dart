final class AccountAlreadyExists implements Exception {
  const AccountAlreadyExists();
}

final class EmailAlreadyInUse implements Exception {
  const EmailAlreadyInUse();
}

final class TermsNotAccepted implements Exception {
  const TermsNotAccepted();
}

final class PostalCodeNotFound implements Exception {
  const PostalCodeNotFound();
}

final class PostalCodeServiceUnavailable implements Exception {
  const PostalCodeServiceUnavailable();
}

final class CnpjNotFound implements Exception {
  const CnpjNotFound();
}

final class CnpjServiceUnavailable implements Exception {
  const CnpjServiceUnavailable();
}
