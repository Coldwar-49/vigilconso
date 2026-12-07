import 'dart:convert';

/// Valeurs SharedPreferences pour amorcer des abonnements et des lus en test.
Map<String, Object> subscriptionPrefs({
  List<String> brands = const [],
  List<String> categories = const [],
  List<String> readIds = const [],
}) =>
    {
      'subscription_brands': jsonEncode(brands),
      'subscription_categories': jsonEncode(categories),
      'read_rappels': readIds,
    };
