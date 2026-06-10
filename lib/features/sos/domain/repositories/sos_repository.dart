import '../entities/sos_incident.dart';

abstract class SosRepository {
  Future<String> createIncident(SosIncident incident);
  Stream<SosIncident?> watchIncident(String incidentId);
  Future<void> updateIncidentStatus(String incidentId, SosState status);
  Future<void> updateLiveLocation(String incidentId, SosTrackingLocation location);
  Stream<List<SosTrackingLocation>> watchTrackingLocations(String incidentId);
  Future<void> updateResponderLiveLocation(String incidentId, SosTrackingLocation location);
  Stream<List<SosTrackingLocation>> watchResponderTrackingLocations(String incidentId);
  Future<void> cancelIncident(String incidentId);
  Future<void> resolveIncident(String incidentId);
  Future<void> deleteIncident(String incidentId);
  Stream<List<SosIncident>> watchAllActiveIncidents();
  Stream<List<SosIncident>> watchAllIncidents();
  Future<List<SosIncident>> getAllIncidents();
  Future<void> assignResponder(String incidentId, String responderId);
}
