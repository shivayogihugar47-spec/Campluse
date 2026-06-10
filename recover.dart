import 'dart:convert';
import 'dart:io';

void main() {
  final path = r'C:\Users\LENOVO\.gemini\antigravity-ide\brain\b5139427-ca1e-4fa2-aa90-74d05fad93f7\.system_generated\logs\transcript.jsonl';
  final lines = File(path).readAsLinesSync();
  String? lastContent;
  
  for (final line in lines) {
    if (line.contains('admin_dashboard_screen.dart') && line.contains('write_to_file')) {
      try {
        final Map<String, dynamic> data = jsonDecode(line);
        if (data.containsKey('tool_calls')) {
          final calls = data['tool_calls'] as List;
          for (final call in calls) {
            if (call['function']['name'] == 'default_api:write_to_file') {
              final argsStr = call['function']['arguments'] as String;
              final args = jsonDecode(argsStr);
              if (args['TargetFile']?.toString().contains('admin_dashboard_screen.dart') == true) {
                lastContent = args['CodeContent'];
              }
            }
          }
        }
      } catch (e) {
        // Ignore JSON errors
      }
    }
  }
  
  if (lastContent != null) {
    File(r'd:\Campulse\lib\features\admin\presentation\screens\admin_dashboard_screen.dart').writeAsStringSync(lastContent);
    print('Recovered file to d:\\Campulse\\lib\\features\\admin\\presentation\\screens\\admin_dashboard_screen.dart');
  } else {
    print('Could not find full write_to_file.');
  }
}
