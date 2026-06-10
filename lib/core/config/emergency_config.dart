class EmergencyConfig {
  /// Primary Emergency Hotline Number (Campus Command HUD)
  static const String primaryHotline = "9119119110";

  /// Secondary Backup Emergency Number (Chief of Security Officer)
  static const String backupHotline = "9119119111";

  /// Secondary Patrol Officer Dispatch Desk
  static const String patrolDesk = "9119119112";

  /// Bounding Coordinates of the KLS GIT Campus to snap coordinate anomalies
  static const double minLat = 15.8120;
  static const double maxLat = 15.8180;
  static const double minLng = 74.4840;
  static const double maxLng = 74.4910;

  /// Default Snapped Coordinate for Campus Demos (Center of KLS GIT Campus)
  static const double defaultLat = 15.8152586;
  static const double defaultLng = 74.4872309;
}
