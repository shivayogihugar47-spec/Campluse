class PostIncidentService {
  /// Returns a list of resources based on the emergency type
  List<SupportResource> getResourcesForType(String emergencyType) {
    switch (emergencyType) {
      case 'Medical':
        return [
          SupportResource(
            title: 'Campus Health Center',
            desc: 'Schedule a follow-up appointment.',
            actionLabel: 'Book Now',
            icon: '🏥',
          ),
          SupportResource(
            title: 'Insurance Claims',
            desc: 'Get help with medical billing.',
            actionLabel: 'View Guide',
            icon: '📄',
          ),
        ];
      case 'Accident':
        return [
          SupportResource(
            title: 'Grief & Trauma Counseling',
            desc: 'Confidential support available 24/7.',
            actionLabel: 'Talk to Someone',
            icon: '💬',
          ),
          SupportResource(
            title: 'Legal Aid Office',
            desc: 'Consult about building an incident report.',
            actionLabel: 'Contact Office',
            icon: '⚖️',
          ),
          SupportResource(
            title: 'Title IX Office',
            desc: 'Resources for harassment and assault.',
            actionLabel: 'File Report',
            icon: '🛡️',
          ),
        ];
      default:
        return [
          SupportResource(
            title: 'General Counseling',
            desc: 'Its okay to not be okay after an emergency.',
            actionLabel: 'Request Session',
            icon: '🤝',
          ),
        ];
    }
  }
}

class SupportResource {
  final String title;
  final String desc;
  final String actionLabel;
  final String icon;

  SupportResource({
    required this.title,
    required this.desc,
    required this.actionLabel,
    required this.icon,
  });
}
