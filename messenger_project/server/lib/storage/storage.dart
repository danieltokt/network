import '../models/models.dart';

class Storage {
  // Хранение данных в памяти
  final Map<String, User> _users = {};           // id -> User
  final Map<String, String> _phoneToUserId = {}; // phone -> userId
  final Map<String, Chat> _chats = {};           // id -> Chat
  final Map<String, List<Message>> _messages = {}; // chatId -> List<Message>
  
  // === ПОЛЬЗОВАТЕЛИ ===
  
  User? getUserById(String id) => _users[id];
  
  User? getUserByPhone(String phone) {
    final userId = _phoneToUserId[phone];
    return userId != null ? _users[userId] : null;
  }
  
  User createUser(String phone, String name) {
    final id = _generateId();
    final user = User(
      id: id,
      phone: phone,
      name: name,
      createdAt: DateTime.now(),
    );
    _users[id] = user;
    _phoneToUserId[phone] = id;
    return user;
  }
  
  List<User> getAllUsers() => _users.values.toList();
  
  List<User> searchUsers(String query) {
    final q = query.toLowerCase();
    return _users.values.where((u) => 
      u.name.toLowerCase().contains(q) || 
      u.phone.contains(q)
    ).toList();
  }
  
  void setUserOnline(String userId, bool online) {
    _users[userId]?.isOnline = online;
  }
  
  // === ЧАТЫ ===
  
  Chat? getChatById(String id) => _chats[id];
  
  List<Chat> getUserChats(String userId) {
    return _chats.values
        .where((chat) => chat.memberIds.contains(userId))
        .toList()
      ..sort((a, b) => (b.lastMessageTime ?? b.createdAt)
          .compareTo(a.lastMessageTime ?? a.createdAt));
  }
  
  // Найти личный чат между двумя пользователями
  Chat? findPrivateChat(String userId1, String userId2) {
    try {
      return _chats.values.firstWhere(
        (chat) => chat.type == ChatType.private &&
            chat.memberIds.contains(userId1) &&
            chat.memberIds.contains(userId2),
      );
    } catch (e) {
      return null;
    }
  }
  
  Chat createPrivateChat(String userId1, String userId2, String chatName) {
    // Проверяем, нет ли уже такого чата
    final existing = findPrivateChat(userId1, userId2);
    if (existing != null) return existing;
    
    final id = _generateId();
    final chat = Chat(
      id: id,
      name: chatName,
      type: ChatType.private,
      memberIds: [userId1, userId2],
      createdAt: DateTime.now(),
    );
    _chats[id] = chat;
    _messages[id] = [];
    return chat;
  }
  
  Chat createGroupChat(String name, String creatorId, List<String> memberIds) {
    final id = _generateId();
    final allMembers = {...memberIds, creatorId}.toList();
    final chat = Chat(
      id: id,
      name: name,
      type: ChatType.group,
      memberIds: allMembers,
      creatorId: creatorId,
      createdAt: DateTime.now(),
    );
    _chats[id] = chat;
    _messages[id] = [];
    return chat;
  }
  
  void addUserToChat(String chatId, String userId) {
    final chat = _chats[chatId];
    if (chat != null && !chat.memberIds.contains(userId)) {
      chat.memberIds.add(userId);
    }
  }
  
  void removeUserFromChat(String chatId, String userId) {
    final chat = _chats[chatId];
    if (chat != null) {
      chat.memberIds.remove(userId);
    }
  }
  
  // === СООБЩЕНИЯ ===
  
  List<Message> getChatMessages(String chatId, {int limit = 50, int offset = 0}) {
    final messages = _messages[chatId] ?? [];
    final sorted = messages.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    
    if (offset >= sorted.length) return [];
    final end = (offset + limit).clamp(0, sorted.length);
    return sorted.sublist(offset, end);
  }
  
  Message addMessage(String chatId, String senderId, String content, {MessageType type = MessageType.text}) {
    final id = _generateId();
    final message = Message(
      id: id,
      chatId: chatId,
      senderId: senderId,
      content: content,
      timestamp: DateTime.now(),
      type: type,
    );
    
    _messages.putIfAbsent(chatId, () => []);
    _messages[chatId]!.add(message);
    
    // Обновляем последнее сообщение в чате
    final chat = _chats[chatId];
    if (chat != null) {
      chat.lastMessage = content;
      chat.lastMessageTime = message.timestamp;
    }
    
    return message;
  }
  
  void markMessageAsRead(String messageId) {
    for (final messages in _messages.values) {
      for (final msg in messages) {
        if (msg.id == messageId) {
          msg.isRead = true;
          return;
        }
      }
    }
  }
  
  // === УТИЛИТЫ ===
  
  int _idCounter = 0;
  String _generateId() {
    _idCounter++;
    return '${DateTime.now().millisecondsSinceEpoch}_$_idCounter';
  }
}