import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart' as models;
import 'websocket_service.dart';

class AppState extends ChangeNotifier {
  final WebSocketService _ws = WebSocketService();
  StreamSubscription? _subscription;
  
  models.User? currentUser;
  List<models.User> users = [];
  List<models.Chat> chats = [];
  Map<String, List<models.Message>> messages = {};
  
  bool isConnecting = false;
  bool isAuthenticated = false;
  String? error;
  bool needsRegistration = false;
  
  WebSocketService get ws => _ws;
  
  Future<bool> connect(String host, int port) async {
  isConnecting = true;
  error = null;
  notifyListeners();
  
  try {
    await _ws.connect(host, port).timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        throw Exception('Timeout');
      },
    );
    _listenToMessages();
    isConnecting = false;
    notifyListeners();
    return true;
  } catch (e) {
    print('❌ ОШИБКА ПОДКЛЮЧЕНИЯ: $e'); // ВАЖНО
    error = 'Не удалось подключиться: $e';
    isConnecting = false;
    notifyListeners();
    return false;
  }
}
  
  void _listenToMessages() {
    _subscription = _ws.messages.listen((msg) {
      switch (msg.action) {
        case models.Actions.authSuccess:
          _handleAuthSuccess(msg.data);
        case models.Actions.authError:
          _handleAuthError(msg.data);
        case models.Actions.usersList:
          _handleUsersList(msg.data);
        case models.Actions.chatsList:
          _handleChatsList(msg.data);
        case models.Actions.chatCreated:
          _handleChatCreated(msg.data);
        case models.Actions.newMessage:
          _handleNewMessage(msg.data);
        case models.Actions.messagesHistory:
          _handleMessagesHistory(msg.data);
        case models.Actions.userOnline:
          _handleUserStatus(msg.data, true);
        case models.Actions.userOffline:
          _handleUserStatus(msg.data, false);
        case models.Actions.groupUpdated:
          _handleGroupUpdated(msg.data);
        case models.Actions.error:
          error = msg.data['message'];
          notifyListeners();
      }
    });
  }
  
  void _handleAuthSuccess(Map<String, dynamic> data) {
    currentUser = models.User.fromJson(data['user']);
    isAuthenticated = true;
    needsRegistration = false;
    error = null;
    _ws.getChats();
    _ws.getUsers();
    notifyListeners();
  }
  
  void _handleAuthError(Map<String, dynamic> data) {
    error = data['message'];
    needsRegistration = data['needsRegistration'] ?? false;
    notifyListeners();
  }
  
  void _handleUsersList(Map<String, dynamic> data) {
    users = (data['users'] as List)
        .map((u) => models.User.fromJson(u))
        .toList();
    notifyListeners();
  }
  
  void _handleChatsList(Map<String, dynamic> data) {
    chats = (data['chats'] as List)
        .map((c) => models.Chat.fromJson(c))
        .toList();
    notifyListeners();
  }
  
  void _handleChatCreated(Map<String, dynamic> data) {
    final chat = models.Chat.fromJson(data['chat']);
    final idx = chats.indexWhere((c) => c.id == chat.id);
    if (idx == -1) {
      chats.insert(0, chat);
    }
    notifyListeners();
  }
  
  void _handleNewMessage(Map<String, dynamic> data) {
    final message = models.Message.fromJson(data['message']);
    messages.putIfAbsent(message.chatId, () => []);
    
    if (!messages[message.chatId]!.any((m) => m.id == message.id)) {
      messages[message.chatId]!.add(message);
    }
    
    final chatIdx = chats.indexWhere((c) => c.id == message.chatId);
    if (chatIdx != -1) {
      chats[chatIdx].lastMessage = message.content;
      chats[chatIdx].lastMessageTime = message.timestamp;
      final chat = chats.removeAt(chatIdx);
      chats.insert(0, chat);
    }
    
    notifyListeners();
  }
  
  void _handleMessagesHistory(Map<String, dynamic> data) {
    final chatId = data['chatId'] as String;
    final msgs = (data['messages'] as List)
        .map((m) => models.Message.fromJson(m))
        .toList();
    messages[chatId] = msgs;
    notifyListeners();
  }
  
  void _handleUserStatus(Map<String, dynamic> data, bool online) {
    final user = models.User.fromJson(data['user']);
    final idx = users.indexWhere((u) => u.id == user.id);
    if (idx != -1) {
      users[idx].isOnline = online;
      notifyListeners();
    }
  }
  
  void _handleGroupUpdated(Map<String, dynamic> data) {
    final chat = models.Chat.fromJson(data['chat']);
    final idx = chats.indexWhere((c) => c.id == chat.id);
    if (idx != -1) {
      chats[idx] = chat;
    } else {
      chats.add(chat);
    }
    notifyListeners();
  }
  
  void login(String phone) {
    error = null;
    needsRegistration = false;
    _ws.login(phone);
  }
  
  void register(String phone, String name) {
    error = null;
    _ws.register(phone, name);
  }
  
  void createChat(String userId) {
    _ws.createChat(userId);
  }
  
  void createGroup(String name, List<String> memberIds) {
    _ws.createGroup(name, memberIds);
  }
  
  void sendMessage(String chatId, String content) {
    _ws.sendMessage(chatId, content);
  }
  
  void loadMessages(String chatId) {
    _ws.getMessages(chatId);
  }
  
  void logout() {
    currentUser = null;
    isAuthenticated = false;
    chats.clear();
    messages.clear();
    _ws.disconnect();
    notifyListeners();
  }
  
  @override
  void dispose() {
    _subscription?.cancel();
    _ws.dispose();
    super.dispose();
  }
}