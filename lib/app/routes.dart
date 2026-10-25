import 'package:conecta/core/domain/role.dart';

abstract final class Routes {
  static const signIn = 'sign-in';
  static const signUp = 'sign-up';
  static const operatorSignIn = 'operator-sign-in';
  static const customerHome = 'customer-home';
  static const adminHome = 'admin-home';
  static const attendantHome = 'attendant-home';
  static const systemHome = 'system-home';
}

String homeRoute(Role role) {
  return switch (role) {
    Role.customer => Routes.customerHome,
    Role.admin => Routes.adminHome,
    Role.attendant => Routes.attendantHome,
    Role.system => Routes.systemHome,
    Role.station => Routes.signIn,
  };
}
