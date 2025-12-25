import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _hostController = TextEditingController(text: '192.168.1.100');
  final _portController = TextEditingController(text: '8080');
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isConnected = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.chat_bubble_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Messenger',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 48),

              if (!_isConnected) ...[
                TextField(
                  controller: _hostController,
                  decoration: const InputDecoration(
                    labelText: 'IP адрес сервера',
                    prefixIcon: Icon(Icons.dns),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _portController,
                  decoration: const InputDecoration(
                    labelText: 'Порт',
                    prefixIcon: Icon(Icons.numbers),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: state.isConnecting ? null : _connect,
                  child: state.isConnecting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Подключиться'),
                ),
              ] else ...[
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Номер телефона',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                    hintText: '+996 XXX XXX XXX',
                  ),
                  keyboardType: TextInputType.phone,
                ),

                if (state.needsRegistration) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Ваше имя',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _authenticate,
                  child: Text(
                    state.needsRegistration ? 'Зарегистрироваться' : 'Войти',
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => setState(() => _isConnected = false),
                  child: const Text('Изменить сервер'),
                ),
              ],

              if (state.error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    state.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _connect() async {
    final state = context.read<AppState>();
    final host = _hostController.text.trim();
    final port = int.tryParse(_portController.text) ?? 8081;

    print('🔌 Подключаюсь к $host:$port'); // ДОБАВЬ

    final success = await state.connect(host, port);

    print('✅ Результат: $success'); // ДОБАВЬ

    if (success) {
      setState(() => _isConnected = true);
    }
  }

  void _authenticate() {
    final state = context.read<AppState>();
    final phone = _phoneController.text.trim();

    print('📞 Телефон: $phone'); // ДОБАВЬ
    print('📝 Нужна регистрация: ${state.needsRegistration}'); // ДОБАВЬ

    if (phone.isEmpty) {
      print('❌ Телефон пустой!'); // ДОБАВЬ
      return;
    }

    if (state.needsRegistration) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        print('❌ Имя пустое!'); // ДОБАВЬ
        return;
      }
      print('✅ Регистрация: $phone, $name'); // ДОБАВЬ
      state.register(phone, name);
    } else {
      print('✅ Вход: $phone'); // ДОБАВЬ
      state.login(phone);
    }
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    super.dispose();
  }
}
