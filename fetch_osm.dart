import 'dart:convert';
import 'dart:io';

void main() async {
  final query = '[out:json];(node["amenity"="hospital"](15.80, 74.45, 15.90, 74.55);node["amenity"="police"](15.80, 74.45, 15.90, 74.55);node["amenity"="fire_station"](15.80, 74.45, 15.90, 74.55););out center;';
  
  final url = Uri.parse('https://overpass-api.de/api/interpreter');
  final request = await HttpClient().postUrl(url);
  request.headers.add('Content-Type', 'application/x-www-form-urlencoded');
  request.write('data=\${Uri.encodeComponent(query)}');
  
  final response = await request.close();
  final responseBody = await response.transform(utf8.decoder).join();
  
  File('real_facilities.json').writeAsStringSync(responseBody);
  print('Saved to real_facilities.json');
}
