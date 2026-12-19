String accountRoleLabel(String role) => switch (role) {
  'guard' => 'Security',
  'supervisor' => 'Admin',
  'admin' => 'Admin',
  _ => role,
};
