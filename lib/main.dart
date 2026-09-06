import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const LanChatApp());

class LanChatApp extends StatelessWidget {
  const LanChatApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'LAN Chat',
        theme: ThemeData(colorSchemeSeed: const Color(0xff6750a4), useMaterial3: true),
        home: const ChatPage(),
      );
}

class Peer {
  Peer(this.name, this.address, this.port);
  final String name;
  final String address;
  final int port;
}

class ChatMessage {
  ChatMessage({required this.text, required this.author, required this.time, this.fileName, this.fileSize, this.fileHost, this.filePort});
  final String text, author;
  final DateTime time;
  final String? fileName;
  final int? fileSize;
  final String? fileHost;
  final int? filePort;
  factory ChatMessage.fromJson(Map<String, dynamic> x) => ChatMessage(
        text: x['text'] ?? '', author: x['author'] ?? 'Unknown', time: DateTime.parse(x['time']),
        fileName: x['fileName'], fileSize: x['fileSize'], fileHost: x['fileHost'], filePort: x['filePort'],
      );
  Map<String, dynamic> toJson() => {'text': text, 'author': author, 'time': time.toIso8601String(), 'fileName': fileName, 'fileSize': fileSize, 'fileHost': fileHost, 'filePort': filePort};
}

class ChatService {
  HttpServer? _server;
  RawDatagramSocket? _udp;
  final List<ChatMessage> messages = [];
  final List<Peer> peers = [];
  final String name = 'User-${Random().nextInt(9000) + 1000}';
  int port = 0;
  static const discoveryPort = 45454;
  static const fileServerPort = 45455;
  String get host => Platform.localHostname;

  Future<void> start() async {
    // Keep the file server port stable. A random port makes old chat messages
    // point to a closed port after the desktop app is restarted.
    _server = await HttpServer.bind(InternetAddress.anyIPv4, fileServerPort, shared: true);
    port = fileServerPort;
    _server!.listen(_handle);
    _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, discoveryPort, reuseAddress: true, reusePort: true);
    _udp!.broadcastEnabled = true;
    _udp!.listen((event) {
      final d = _udp!.receive();
      if (d == null) return;
      try {
        final x = jsonDecode(utf8.decode(d.data));
        if (x['type'] == 'lan-chat' && x['name'] != name) {
          final p = Peer(x['name'], d.address.address, x['port']);
          if (!peers.any((e) => e.address == p.address && e.port == p.port)) peers.add(p);
        }
      } catch (_) {}
    });
    Timer.periodic(const Duration(seconds: 3), (_) => _announce());
    _announce();
  }

  void _announce() {
    final data = utf8.encode(jsonEncode({'type': 'lan-chat', 'name': name, 'port': port}));
    _udp?.send(data, InternetAddress('255.255.255.255'), discoveryPort);
  }

  Future<void> _handle(HttpRequest r) async {
    r.response.headers.contentType = ContentType.json;
    try {
      if (r.uri.path == '/info') return _json(r, {'name': name, 'port': port});
      if (r.uri.path == '/messages') return _json(r, {'messages': messages.map((e) => e.toJson()).toList()});
      if (r.uri.path == '/message' && r.method == 'POST') {
        final m = ChatMessage.fromJson(jsonDecode(await utf8.decoder.bind(r).join()));
        messages.add(m); return _json(r, {'ok': true});
      }
      if (r.uri.path == '/upload' && r.method == 'POST') {
        final fileName = Uri.decodeComponent(r.headers.value('x-file-name') ?? 'file.bin');
        final bytes = await r.fold<List<int>>([], (a, b) => a..addAll(b));
        if (r.headers.contentLength >= 0 && r.headers.contentLength != bytes.length) {
          r.response.statusCode = HttpStatus.badRequest;
          return _json(r, {'error': 'incomplete file'});
        }
        messages.add(ChatMessage(text: 'sent a file', author: jsonDecode(r.headers.value('x-author') ?? '"Guest"'), time: DateTime.now(), fileName: fileName, fileSize: bytes.length, fileHost: r.connectionInfo?.remoteAddress.address, filePort: port));
        final dir = Directory('${Directory.systemTemp.path}/lan_chat_files')..createSync(recursive: true);
        await File('${dir.path}/$fileName').writeAsBytes(bytes);
        return _json(r, {'ok': true});
      }
      if (r.uri.path == '/download') {
        // queryParameters is already percent-decoded by Dart. Decoding it again
        // breaks names containing '%' and can turn a valid request into HTTP 500.
        final requestedName = r.uri.queryParameters['name'] ?? '';
        final safeName = requestedName.split(RegExp(r'[\\/]')).last;
        final file = File('${Directory.systemTemp.path}/lan_chat_files/$safeName');
        if (safeName.isNotEmpty && await file.exists()) {
          r.response.headers.contentType = ContentType.binary;
          r.response.headers.contentLength = await file.length();
          await r.response.addStream(file.openRead());
          return r.response.close();
        }
      }
      r.response.statusCode = 404; return _json(r, {'error': 'not found'});
    } catch (e) { r.response.statusCode = 500; return _json(r, {'error': '$e'}); }
  }

  Future<void> _json(HttpRequest r, Object value) async { r.response.write(jsonEncode(value)); await r.response.close(); }
  Future<void> dispose() async { await _server?.close(force: true); _udp?.close(); }
}

class ChatPage extends StatefulWidget { const ChatPage({super.key}); @override State<ChatPage> createState() => _ChatPageState(); }
class _ChatPageState extends State<ChatPage> {
  final service = ChatService(); final input = TextEditingController(); final scroll = ScrollController();
  Timer? refresh; bool ready = false; String? error;
  @override void initState() { super.initState(); _start(); }
  Future<void> _start() async { try { await service.start(); setState(() => ready = true); refresh = Timer.periodic(const Duration(seconds: 2), (_) => _sync()); } catch (e) { setState(() => error = '$e'); } }
  Future<void> _sync() async {
    for (final p in List<Peer>.from(service.peers)) {
      try {
        final c = HttpClient();
        final req = await c.get(p.address, p.port, '/messages');
        final data = jsonDecode(await req.close().then((r) => r.transform(utf8.decoder).join()));
        final incoming = (data['messages'] as List).map((x) {
          final m = ChatMessage.fromJson(x);
          // The peer's own message may contain 127.0.0.1. From our side,
          // downloads must always go back to the peer we queried.
          if (m.fileName != null) {
            return ChatMessage(
              text: m.text,
              author: m.author,
              time: m.time,
              fileName: m.fileName,
              fileSize: m.fileSize,
              fileHost: p.address,
              filePort: p.port,
            );
          }
          return m;
        });
        for (final m in incoming) {
          final index = service.messages.indexWhere((z) => z.time == m.time && z.author == m.author);
          if (index < 0) {
            service.messages.add(m);
          } else if (m.fileName != null) {
            // The peer can get a new HTTP port after restart. Refresh the
            // file endpoint even when the message itself is already known.
            service.messages[index] = m;
          }
        }
        c.close();
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }
  Future<void> _send() async { final text = input.text.trim(); if (text.isEmpty) return; input.clear(); final m = ChatMessage(text: text, author: service.name, time: DateTime.now()); service.messages.add(m); await _broadcast('/message', m.toJson()); setState(() {}); }
  Future<void> _broadcast(String path, Map<String, dynamic> body, {List<int>? bytes, String? fileName}) async {
    for (final p in service.peers) {
      try {
        final c = HttpClient();
        final r = await c.post(p.address, p.port, path);
        if (bytes == null) {
          r.headers.contentType = ContentType.json;
          r.write(jsonEncode(body));
        } else {
          r.headers.contentType = ContentType.binary;
          r.contentLength = bytes.length;
          r.headers.set('x-file-name', Uri.encodeComponent(fileName!));
          r.headers.set('x-author', jsonEncode(service.name));
          r.add(bytes);
        }
        final response = await r.close();
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw HttpException('HTTP ${response.statusCode}');
        }
        c.close();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка отправки на ${p.address}: $e')));
      }
    }
  }
  Future<void> _file() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null) return;
    final f = result.files.single;
    final bytes = f.bytes ?? await File(f.path!).readAsBytes();
    final localDir = Directory('${Directory.systemTemp.path}/lan_chat_files')..createSync(recursive: true);
    await File('${localDir.path}/${f.name}').writeAsBytes(bytes);
    final m = ChatMessage(
      text: 'sent a file',
      author: service.name,
      time: DateTime.now(),
      fileName: f.name,
      fileSize: bytes.length,
      fileHost: '127.0.0.1',
      filePort: service.port,
    );
    service.messages.add(m);
    await _broadcast('/upload', m.toJson(), bytes: bytes, fileName: f.name);
    if (mounted) setState(() {});
  }
  Future<void> _download(ChatMessage m) async {
    if (m.fileName == null || m.fileHost == null || m.filePort == null) return;
    try {
      final client = HttpClient();
      final request = await client.get(m.fileHost!, m.filePort!, '/download?name=${Uri.encodeQueryComponent(m.fileName!)}');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final bytes = await response.fold<List<int>>([], (a, b) => a..addAll(b));
      if (Platform.isAndroid) {
        final savedPath = await const MethodChannel('lan_chat/downloads').invokeMethod<String>(
          'saveToDownloads',
          <String, dynamic>{'name': m.fileName, 'bytes': Uint8List.fromList(bytes)},
        );
        client.close();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Файл сохранён: ${savedPath ?? 'Downloads'}')));
        return;
      }
      Directory baseDir;
      try {
        baseDir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      } catch (_) {
        baseDir = await getApplicationDocumentsDirectory();
      }
      final dir = Directory('${baseDir.path}/LAN Chat')..createSync(recursive: true);
      final path = '${dir.path}/${m.fileName}';
      await File(path).writeAsBytes(bytes);
      client.close();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Файл сохранён: $path')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка скачивания: $e')));
    }
  }
  @override void dispose() { refresh?.cancel(); service.dispose(); input.dispose(); scroll.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('LAN Chat'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(child: Text(ready ? '${service.peers.length} в сети' : 'Подключение…')),
          ),
        ],
      ),
      body: error != null
          ? Center(child: Text(error!))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  color: scheme.surfaceContainerHighest,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Вы: ${service.name}  •  порт ${service.port}\nУстройства обнаруживаются автоматически в одной Wi‑Fi сети.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: service.messages.length,
                    itemBuilder: (_, i) {
                      final m = service.messages[i];
                      final mine = m.author == service.name;
                      return Align(
                        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Card(
                          color: mine ? scheme.primaryContainer : null,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.author, style: const TextStyle(fontWeight: FontWeight.bold)),
                                m.fileName == null
                                    ? Text(m.text)
                                    : InkWell(
                                        onTap: () => _download(m),
                                        child: Text('📎 ${m.fileName} (${_size(m.fileSize!)})', style: const TextStyle(decoration: TextDecoration.underline)),
                                      ),
                                Text(
                                  '${m.time.hour.toString().padLeft(2, '0')}:${m.time.minute.toString().padLeft(2, '0')}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        IconButton(onPressed: _file, icon: const Icon(Icons.attach_file)),
                        Expanded(
                          child: TextField(
                            controller: input,
                            onSubmitted: (_) => _send(),
                            decoration: const InputDecoration(hintText: 'Сообщение…', border: OutlineInputBorder()),
                          ),
                        ),
                        IconButton(onPressed: _send, icon: const Icon(Icons.send)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
  String _size(int n) => n < 1024 ? '$n Б' : n < 1048576 ? '${(n / 1024).toStringAsFixed(1)} КБ' : '${(n / 1048576).toStringAsFixed(1)} МБ';
}
