import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  final _messageController = StreamController<WSMessage>.broadcast();

  Stream<WSMessage> get messages => _messageController.stream;
  bool get isConnected => _channel != null;

  // Подключение к серверу
  Future<void> connect(String host, int port) async {
    try {
      final uri = Uri.parse('ws://$host:$port');
      print('🔌 Подключаюсь к $uri');

      _channel = WebSocketChannel.connect(uri);

      // ВАЖНО: ждём первого сообщения чтобы убедиться что подключились
      await _channel!.ready; // ДОБАВЬ ЭТУ СТРОКУ

      print('✅ WebSocket подключен!');

      _channel!.stream.listen(
        (data) {
          print('📨 Получено: $data');
          final json = jsonDecode(data as String);
          final message = WSMessage.fromJson(json);
          _messageController.add(message);
        },
        onError: (e) {
          print('❌ WebSocket error: $e');
        },
        onDone: () {
          print('👋 WebSocket closed');
          _channel = null;
        },
      );
    } catch (e) {
      print('❌ Connection error: $e');
      rethrow;
    }
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }

  void send(WSMessage message) {
    if (_channel != null) {
      print('📤 Отправляю: ${message.action} ${message.data}'); // ДОБАВЬ
      _channel!.sink.add(jsonEncode(message.toJson()));
    } else {
      print('❌ WebSocket не подключен!'); // ДОБАВЬ
    }
  }

  // === Удобные методы для действий ===

  void register(String phone, String name) {
    send(
      WSMessage(action: Actions.register, data: {'phone': phone, 'name': name}),
    );
  }

  void login(String phone) {
    send(WSMessage(action: Actions.login, data: {'phone': phone}));
  }

  void getUsers() {
    send(WSMessage(action: Actions.getUsers, data: {}));
  }

  void searchUsers(String query) {
    send(WSMessage(action: Actions.searchUsers, data: {'query': query}));
  }

  void getChats() {
    send(WSMessage(action: Actions.getChats, data: {}));
  }

  void createChat(String userId) {
    send(WSMessage(action: Actions.createChat, data: {'userId': userId}));
  }

  void createGroup(String name, List<String> memberIds) {
    send(
      WSMessage(
        action: Actions.createGroup,
        data: {'name': name, 'memberIds': memberIds},
      ),
    );
  }

  void addToGroup(String chatId, String userId) {
    send(
      WSMessage(
        action: Actions.addToGroup,
        data: {'chatId': chatId, 'userId': userId},
      ),
    );
  }

  void leaveGroup(String chatId) {
    send(WSMessage(action: Actions.leaveGroup, data: {'chatId': chatId}));
  }

  void sendMessage(String chatId, String content) {
    send(
      WSMessage(
        action: Actions.sendMessage,
        data: {'chatId': chatId, 'content': content},
      ),
    );
  }

  void getMessages(String chatId, {int limit = 50, int offset = 0}) {
    send(
      WSMessage(
        action: Actions.getMessages,
        data: {'chatId': chatId, 'limit': limit, 'offset': offset},
      ),
    );
  }

  void markAsRead(String messageId) {
    send(
      WSMessage(action: Actions.messageRead, data: {'messageId': messageId}),
    );
  }

  void dispose() {
    disconnect();
    _messageController.close();
  }
}
