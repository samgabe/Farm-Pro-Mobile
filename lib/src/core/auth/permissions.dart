const rolePermissions = <String, List<String>>{
  'owner': [
    'dashboard',
    'insights',
    'animals',
    'health',
    'feeding',
    'breeding',
    'production',
    'expenses',
    'sales',
    'reports',
    'users',
  ],
  'manager': [
    'dashboard',
    'insights',
    'animals',
    'health',
    'feeding',
    'breeding',
    'production',
    'expenses',
    'sales',
    'reports',
    'users',
  ],
  'veterinarian': [
    'dashboard',
    'insights',
    'animals',
    'health',
    'feeding',
    'reports',
  ],
  'worker': [
    'dashboard',
    'insights',
    'animals',
    'production',
    'feeding',
  ],
};

const roleActions = <String, List<String>>{
  'owner': [
    'animals.write',
    'health.write',
    'feeding.write',
    'breeding.write',
    'production.create',
    'production.manage',
    'expenses.write',
    'sales.write',
    'users.manage',
    'reports.generate',
    'etims.manage',
  ],
  'manager': [
    'animals.write',
    'health.write',
    'feeding.write',
    'breeding.write',
    'production.create',
    'production.manage',
    'expenses.write',
    'sales.write',
    'reports.generate',
    'etims.manage',
  ],
  'veterinarian': [
    'health.write',
    'feeding.write',
  ],
  'worker': [
    'production.create',
  ],
};

bool hasRouteAccess(String role, String routeKey) {
  final allowed = rolePermissions[role.toLowerCase()] ?? const <String>[];
  return allowed.contains(routeKey);
}

bool hasActionAccess(String role, String actionKey) {
  final allowed = roleActions[role.toLowerCase()] ?? const <String>[];
  return allowed.contains(actionKey);
}
