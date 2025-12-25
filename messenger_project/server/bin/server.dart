import 'dart:convert';
import 'dart:io';
import '../lib/models/models.dart';
import '../lib/storage/storage.dart';

class MessengerServer {
  final Storage storage = Storage();
  final Map<String, WebSocket> _connections = {}; // userId -> WebSocket
  final Map<WebSocket, String> _socketToUser = {}; // WebSocket -> userId
  
  Future<void> start(String host, int port) async {
    final server = await HttpServer.bind(host, port);
    print('🚀 Сервер запущен на ws://$host:$port');
    
    await for (HttpRequest request in server) {
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        WebSocket socket = await WebSocketTransformer.upgrade(request);
        _handleConnection(socket);
      } else {
        request.response
          ..statusCode = HttpStatus.forbidden
          ..write('WebSocket only')
          ..close();
      }
    }
  }
  
  void _handleConnection(WebSocket socket) {
    print('📱 Новое подключение');
    
    socket.listen(
      (data) => _handleMessage(socket, data),
      onDone: () => _handleDisconnect(socket),
      onError: (e) => print('❌ Ошибка: $e'),
    );
  }
  
  void _handleDisconnect(WebSocket socket) {
    final userId = _socketToUser[socket];
    if (userId != null) {
      storage.setUserOnline(userId, false);
      _connections.remove(userId);
      _socketToUser.remove(socket);
      _broadcastUserStatus(userId, false);
      print('👋 Пользователь $userId отключился');
    }
  }
  
  void _handleMessage(WebSocket socket, dynamic data) {
    try {
      final json = jsonDecode(data as String);
      final msg = WSMessage.fromJson(json);
      
      print('📨 ${msg.action}: ${msg.data}');
      
      switch (msg.action) {
        case Actions.register:
          _handleRegister(socket, msg.data);
        case Actions.login:
          _handleLogin(socket, msg.data);
        case Actions.getUsers:
          _handleGetUsers(socket);
        case Actions.searchUsers:
          _handleSearchUsers(socket, msg.data);
        case Actions.createChat:
          _handleCreateChat(socket, msg.data);
        case Actions.createGroup:
          _handleCreateGroup(socket, msg.data);
        case Actions.getChats:
          _handleGetChats(socket);
        case Actions.sendMessage:
          _handleSendMessage(socket, msg.data);
        case Actions.getMessages:
          _handleGetMessages(socket, msg.data);
        case Actions.addToGroup:
          _handleAddToGroup(socket, msg.data);
        case Actions.leaveGroup:
          _handleLeaveGroup(socket, msg.data);
        case Actions.messageRead:
          _handleMessageRead(socket, msg.data);
        default:
          _sendError(socket, 'Неизвестное действие: ${msg.action}');
      }
    } catch (e) {
      print('❌ Ошибка обработки: $e');
      _sendError(socket, 'Ошибка обработки сообщения');
    }
  }
  
  // === АВТОРИЗАЦИЯ ===
  
  void _handleRegister(WebSocket socket, Map<String, dynamic> data) {
    final phone = data['phone'] as String?;
    final name = data['name'] as String?;
    
    if (phone == null || name == null) {
      _sendError(socket, 'Требуется телефон и имя');
      return;
    }
    
    if (storage.getUserByPhone(phone) != null) {
      _sendError(socket, 'Пользователь с таким номером уже существует');
      return;
    }
    
    final user = storage.createUser(phone, name);
    _authenticateUser(socket, user);
  }
  
  void _handleLogin(WebSocket socket, Map<String, dynamic> data) {
    final phone = data['phone'] as String?;
    
    if (phone == null) {
      _sendError(socket, 'Требуется номер телефона');
      return;
    }
    
    final user = storage.getUserByPhone(phone);
    if (user == null) {
      _send(socket, WSMessage(action: Actions.authError, data: {
        'message': 'Пользователь не найден',
        'needsRegistration': true,
      }));
      return;
    }
    
    _authenticateUser(socket, user);
  }
  
  void _authenticateUser(WebSocket socket, User user) {
    // Закрываем старое соединение если есть
    _connections[user.id]?.close();
    
    _connections[user.id] = socket;
    _socketToUser[socket] = user.id;
    storage.setUserOnline(user.id, true);
    
    _send(socket, WSMessage(action: Actions.authSuccess, data: {
      'user': user.toJson(),
    }));
    
    _broadcastUserStatus(user.id, true);
    print('✅ Авторизован: ${user.name} (${user.phone})');
  }
  
  // === ПОЛЬЗОВАТЕЛИ ===
  
  void _handleGetUsers(WebSocket socket) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final users = storage.getAllUsers()
        .where((u) => u.id != userId)
        .map((u) => u.toJson())
        .toList();
    
    _send(socket, WSMessage(action: Actions.usersList, data: {
      'users': users,
    }));
  }
  
  void _handleSearchUsers(WebSocket socket, Map<String, dynamic> data) {
    final query = data['query'] as String? ?? '';
    final userId = _socketToUser[socket];
    
    final users = storage.searchUsers(query)
        .where((u) => u.id != userId)
        .map((u) => u.toJson())
        .toList();
    
    _send(socket, WSMessage(action: Actions.usersList, data: {
      'users': users,
    }));
  }
  
  // === ЧАТЫ ===
  
  void _handleCreateChat(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final otherUserId = data['userId'] as String?;
    if (otherUserId == null) {
      _sendError(socket, 'Не указан пользователь');
      return;
    }
    
    final otherUser = storage.getUserById(otherUserId);
    if (otherUser == null) {
      _sendError(socket, 'Пользователь не найден');
      return;
    }
    
    final chat = storage.createPrivateChat(userId, otherUserId, otherUser.name);
    
    _send(socket, WSMessage(action: Actions.chatCreated, data: {
      'chat': chat.toJson(),
    }));
    
    // Уведомляем второго пользователя
    final otherSocket = _connections[otherUserId];
    if (otherSocket != null) {
      final currentUser = storage.getUserById(userId);
      final chatForOther = Chat(
        id: chat.id,
        name: currentUser?.name ?? 'Чат',
        type: chat.type,
        memberIds: chat.memberIds,
        createdAt: chat.createdAt,
      );
      _send(otherSocket, WSMessage(action: Actions.chatCreated, data: {
        'chat': chatForOther.toJson(),
      }));
    }
  }
  
  void _handleCreateGroup(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final name = data['name'] as String?;
    final memberIds = List<String>.from(data['memberIds'] ?? []);
    
    if (name == null || name.isEmpty) {
      _sendError(socket, 'Укажите название группы');
      return;
    }
    
    final chat = storage.createGroupChat(name, userId, memberIds);
    
    // Уведомляем всех участников
    for (final memberId in chat.memberIds) {
      final memberSocket = _connections[memberId];
      if (memberSocket != null) {
        _send(memberSocket, WSMessage(action: Actions.chatCreated, data: {
          'chat': chat.toJson(),
        }));
      }
    }
  }
  
  void _handleGetChats(WebSocket socket) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final chats = storage.getUserChats(userId);
    
    // Для приватных чатов заменяем название на имя собеседника
    final chatsJson = chats.map((chat) {
      if (chat.type == ChatType.private) {
        final otherUserId = chat.memberIds.firstWhere((id) => id != userId);
        final otherUser = storage.getUserById(otherUserId);
        return {
          ...chat.toJson(),
          'name': otherUser?.name ?? 'Чат',
          'otherUser': otherUser?.toJson(),
        };
      }
      return chat.toJson();
    }).toList();
    
    _send(socket, WSMessage(action: Actions.chatsList, data: {
      'chats': chatsJson,
    }));
  }
  
  void _handleAddToGroup(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final chatId = data['chatId'] as String?;
    final newUserId = data['userId'] as String?;
    
    if (chatId == null || newUserId == null) return;
    
    final chat = storage.getChatById(chatId);
    if (chat == null || chat.type != ChatType.group) return;
    
    storage.addUserToChat(chatId, newUserId);
    
    // Уведомляем всех участников
    for (final memberId in chat.memberIds) {
      final memberSocket = _connections[memberId];
      if (memberSocket != null) {
        _send(memberSocket, WSMessage(action: Actions.groupUpdated, data: {
          'chat': chat.toJson(),
        }));
      }
    }
  }
  
  void _handleLeaveGroup(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final chatId = data['chatId'] as String?;
    if (chatId == null) return;
    
    storage.removeUserFromChat(chatId, userId);
    
    final chat = storage.getChatById(chatId);
    if (chat != null) {
      for (final memberId in chat.memberIds) {
        final memberSocket = _connections[memberId];
        if (memberSocket != null) {
          _send(memberSocket, WSMessage(action: Actions.groupUpdated, data: {
            'chat': chat.toJson(),
          }));
        }
      }
    }
  }
  
  // === СООБЩЕНИЯ ===
  
  void _handleSendMessage(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final chatId = data['chatId'] as String?;
    final content = data['content'] as String?;
    
    if (chatId == null || content == null || content.isEmpty) {
      _sendError(socket, 'Пустое сообщение');
      return;
    }
    
    final chat = storage.getChatById(chatId);
    if (chat == null || !chat.memberIds.contains(userId)) {
      _sendError(socket, 'Чат не найден');
      return;
    }
    
    final message = storage.addMessage(chatId, userId, content);
    
    // Отправляем сообщение всем участникам чата
    for (final memberId in chat.memberIds) {
      final memberSocket = _connections[memberId];
      if (memberSocket != null) {
        _send(memberSocket, WSMessage(action: Actions.newMessage, data: {
          'message': message.toJson(),
        }));
      }
    }
  }
  
  void _handleGetMessages(WebSocket socket, Map<String, dynamic> data) {
    final userId = _socketToUser[socket];
    if (userId == null) return;
    
    final chatId = data['chatId'] as String?;
    final limit = data['limit'] as int? ?? 50;
    final offset = data['offset'] as int? ?? 0;
    
    if (chatId == null) return;
    
    final messages = storage.getChatMessages(chatId, limit: limit, offset: offset);
    
    _send(socket, WSMessage(action: Actions.messagesHistory, data: {
      'chatId': chatId,
      'messages': messages.map((m) => m.toJson()).toList(),
    }));
  }
  
  void _handleMessageRead(WebSocket socket, Map<String, dynamic> data) {
    final messageId = data['messageId'] as String?;
    if (messageId == null) return;
    
    storage.markMessageAsRead(messageId);
  }
  
  // === УТИЛИТЫ ===
  
  void _send(WebSocket socket, WSMessage message) {
    socket.add(jsonEncode(message.toJson()));
  }
  
  void _sendError(WebSocket socket, String message) {
    _send(socket, WSMessage(action: Actions.error, data: {'message': message}));
  }
  
  void _broadcastUserStatus(String userId, bool online) {
    final user = storage.getUserById(userId);
    if (user == null) return;
    
    final action = online ? Actions.userOnline : Actions.userOffline;
    final message = WSMessage(action: action, data: {'user': user.toJson()});
    
    for (final socket in _connections.values) {
      _send(socket, message);
    }
  }
}

void main() async {
  final server = MessengerServer();
  await server.start('0.0.0.0', 8081);
}