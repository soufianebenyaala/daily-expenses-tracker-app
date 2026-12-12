/// Route paths and names. Navigate with names (`context.goNamed`) so paths can
/// change without touching feature code.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const resetPassword = '/reset-password';
  static const updatePassword = '/update-password';

  static const home = '/home';
  static const transactions = '/transactions';
  static const statistics = '/statistics';
  static const budgets = '/budgets';
  static const settings = '/settings';

  /// Relative to [transactions].
  static const newTransaction = 'new';
  static const editTransaction = ':id/edit';

  /// Relative to [settings].
  static const categories = 'categories';

  /// Relative to [categories]. `new?type=income` preselects the type.
  static const newCategory = 'new';
  static const editCategory = ':id/edit';

  /// Relative to [settings].
  static const privacy = 'privacy';

  /// Routes reachable while signed out.
  static const publicRoutes = {signIn, signUp, resetPassword};
}

abstract final class AppRouteNames {
  static const splash = 'splash';
  static const signIn = 'signIn';
  static const signUp = 'signUp';
  static const resetPassword = 'resetPassword';
  static const updatePassword = 'updatePassword';
  static const home = 'home';
  static const transactions = 'transactions';
  static const statistics = 'statistics';
  static const budgets = 'budgets';
  static const settings = 'settings';
  static const newTransaction = 'newTransaction';
  static const editTransaction = 'editTransaction';
  static const categories = 'categories';
  static const newCategory = 'newCategory';
  static const editCategory = 'editCategory';
  static const privacy = 'privacy';
}
