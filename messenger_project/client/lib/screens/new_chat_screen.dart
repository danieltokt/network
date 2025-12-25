import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    context.read<AppState>().ws.getUsers();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Новый чат'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск по имени или телефону',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (query) {
                if (query.isEmpty) {
                  state.ws.getUsers();
                } else {
                  state.ws.searchUsers(query);
                }
              },
            ),
          ),
          
          Expanded(
            child: state.users.isEmpty
                ? const Center(child: Text('Нет пользователей'))
                : ListView.builder(
                    itemCount: state.users.length,
                    itemBuilder: (context, index) {
                      final user = state.users[index];
                      return ListTile(
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              child: Text(user.name[0].toUpperCase()),
                            ),
                            if (user.isOnline)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(context).colorScheme.surface,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(user.name),
                        subtitle: Text(user.phone),
                        trailing: user.isOnline
                            ? const Text(
                                'онлайн',
                                style: TextStyle(color: Colors.green),
                              )
                            : null,
                        onTap: () => _startChat(context, state, user),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _startChat(BuildContext context, AppState state, User user) {
    final existingChat = state.chats.where((c) =>
      c.type == ChatType.private && c.memberIds.contains(user.id)
    ).firstOrNull;
    
    if (existingChat != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(chat: existingChat)),
      );
    } else {
      state.createChat(user.id);
      
      state.ws.messages.firstWhere(
        (msg) => msg.action == 'chat_created',
      ).then((msg) {
        final chat = Chat.fromJson(msg.data['chat']);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(chat: chat)),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}