// Пользователь
class User {
  final String id;
  final String phone;
  final String name;
  final DateTime createdAt;
  bool isOnline;

  User({
    required this.id,
    required this.phone,
    required this.name,
    required this.createdAt,
    this.isOnline = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'phone': phone,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'isOnline': isOnline,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    phone: json['phone'],
    name: json['name'],
    createdAt: DateTime.parse(json['createdAt']),
    isOnline: json['isOnline'] ?? false,
  );
}

// Сообщение
class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final DateTime timestamp;
  final MessageType type;
  bool isRead;

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.timestamp,
    this.type = MessageType.text,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'chatId': chatId,
    'senderId': senderId,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'type': type.name,
    'isRead': isRead,
  };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    id: json['id'],
    chatId: json['chatId'],
    senderId: json['senderId'],
    content: json['content'],
    timestamp: DateTime.parse(json['timestamp']),
    type: MessageType.values.byName(json['type'] ?? 'text'),
    isRead: json['isRead'] ?? false,
  );
}

enum MessageType { text, image, file }

// Чат (личный или групповой)
class Chat {
  final String id;
  final String name;
  final ChatType type;
  final List<String> memberIds;
  final String? creatorId;
  final DateTime createdAt;
  String? lastMessage;
  DateTime? lastMessageTime;

  Chat({
    required this.id,
    required this.name,
    required this.type,
    required this.memberIds,
    this.creatorId,
    required this.createdAt,
    this.lastMessage,
    this.lastMessageTime,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'memberIds': memberIds,
    'creatorId': creatorId,
    'createdAt': createdAt.toIso8601String(),
    'lastMessage': lastMessage,
    'lastMessageTime': lastMessageTime?.toIso8601String(),
  };

  factory Chat.fromJson(Map<String, dynamic> json) => Chat(
    id: json['id'],
    name: json['name'],
    type: ChatType.values.byName(json['type']),
    memberIds: List<String>.from(json['memberIds']),
    creatorId: json['creatorId'],
    createdAt: DateTime.parse(json['createdAt']),
    lastMessage: json['lastMessage'],
    lastMessageTime: json['lastMessageTime'] != null 
        ? DateTime.parse(json['lastMessageTime']) 
        : null,
  );
}

enum ChatType { private, group }

// WebSocket сообщения (протокол общения клиент-сервер)
class WSMessage {
  final String action;
  final Map<String, dynamic> data;

  WSMessage({required this.action, required this.data});

  Map<String, dynamic> toJson() => {
    'action': action,
    'data': data,
  };

  factory WSMessage.fromJson(Map<String, dynamic> json) => WSMessage(
    action: json['action'],
    data: Map<String, dynamic>.from(json['data'] ?? {}),
  );
}

// Список всех действий (action) в протоколе
class Actions {
  static const String register = 'register';
  static const String login = 'login';
  static const String logout = 'logout';
  static const String authSuccess = 'auth_success';
  static const String authError = 'auth_error';
  
  static const String sendMessage = 'send_message';
  static const String newMessage = 'new_message';
  static const String messageRead = 'message_read';
  static const String getMessages = 'get_messages';
  static const String messagesHistory = 'messages_history';
  
  static const String createChat = 'create_chat';
  static const String createGroup = 'create_group';
  static const String chatCreated = 'chat_created';
  static const String getChats = 'get_chats';
  static const String chatsList = 'chats_list';
  static const String addToGroup = 'add_to_group';
  static const String leaveGroup = 'leave_group';
  static const String groupUpdated = 'group_updated';
  
  static const String getUsers = 'get_users';
  static const String usersList = 'users_list';
  static const String userOnline = 'user_online';
  static const String userOffline = 'user_offline';
  static const String searchUsers = 'search_users';
  
  static const String error = 'error';
}