import 'dart:convert';
import 'dart:io';

void main() {
  final path = r'C:\Users\LENOVO\.gemini\antigravity-ide\brain\ce1f4d6f-ce40-4210-9e8f-da41732d0952\.system_generated\logs\transcript.jsonl';
  final lines = File(path).readAsLinesSync();
  final out = File('recovery.txt').openWrite();
  
  for (final line in lines) {
    if (line.contains('admin_dashboard_screen.dart')) {
      try {
        final Map<String, dynamic> data = jsonDecode(line);
        if (data.containsKey('tool_calls')) {
          final calls = data['tool_calls'] as List;
          for (final call in calls) {
            if (call['function']['name'] == 'default_api:write_to_file' || 
                call['function']['name'] == 'default_api:replace_file_content' || 
                call['function']['name'] == 'default_api:multi_replace_file_content') {
              
              final argsStr = call['function']['arguments'] as String;
              if (argsStr.contains('admin_dashboard_screen.dart')) {
                out.writeln('=== ' + call['function']['name'] + ' ===');
                out.writeln(argsStr);
                out.writeln('====================================');
              }
            }
          }
        }
      } catch (e) {}
    }
  }
  
  out.close();
  print('Saved recovery info from previous session to recovery.txt');
}
