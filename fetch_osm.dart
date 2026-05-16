import 'dart:io';
import 'dart:convert';

void main() async {
  var request = await HttpClient().postUrl(Uri.parse('https://overpass-api.de/api/interpreter'));
  request.headers.contentType = ContentType.parse('application/x-www-form-urlencoded');
  request.headers.set('User-Agent', 'Campulse/1.0 (test@example.com)');
  request.write('data=' + Uri.encodeQueryComponent('[out:json];(way[building](15.813,74.485,15.817,74.490);node[name](15.813,74.485,15.817,74.490););out center;'));
  var response = await request.close();
  var body = await response.transform(utf8.decoder).join();
  File('overpass.json').writeAsStringSync(body);
}
