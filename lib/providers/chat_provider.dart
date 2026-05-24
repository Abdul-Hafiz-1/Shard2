import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_model.dart';
import '../models/chat_message.dart';
import '../services/openrouter_service.dart';

class ChatProvider extends ChangeNotifier {
  final List<AIModel> availableModels = AIModel.availableModels;

  Set<String> _selectedModelIds = {
    'nvidia/nemotron-3-super-120b-a12b:free',
    'minimax/minimax-m2.5:free',
  };

  final List<ChatMessage> _messages = [];
  String _apiKey = '';
  String _activeMode = 'Jury Mode';
  String _userName = 'Elite Member';
  int _avatarIndex = 0;

  bool _isLoggedIn = false;
  bool _isOnboarded = false;
  bool _isGuest = false;
  String _userEmail = '';

  // ---------- Getters ----------
  Set<String> get selectedModelIds => _selectedModelIds;
  List<ChatMessage> get messages => _messages;
  String get apiKey => _apiKey;
  String get activeMode => _activeMode;
  String get userName => _userName;
  int get avatarIndex => _avatarIndex;
  bool get isLoggedIn => _isLoggedIn;
  bool get isOnboarded => _isOnboarded;
  bool get isGuest => _isGuest;
  String get userEmail => _userEmail;

  List<AIModel> get selectedModels =>
      availableModels.where((m) => _selectedModelIds.contains(m.id)).toList();

  String get userInitials {
    final names = _userName.trim().split(RegExp(r'\s+'));
    if (names.isEmpty || _userName.trim().isEmpty) return 'SH';
    if (names.length == 1) {
      final n = names[0];
      return n.length >= 2 ? n.substring(0, 2).toUpperCase() : n[0].toUpperCase();
    }
    return '${names[0][0]}${names[1][0]}'.toUpperCase();
  }

  LinearGradient get avatarGradient {
    final List<List<Color>> palettes = [
      [const Color(0xFF60A5FA), const Color(0xFF3B82F6)],
      [const Color(0xFFF43F5E), const Color(0xFFBE123C)],
      [const Color(0xFF10B981), const Color(0xFF047857)],
      [const Color(0xFFEAB308), const Color(0xFFB45309)],
      [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)],
    ];
    final idx = userInitials.hashCode.abs() % palettes.length;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: palettes[idx],
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Account registry helpers
  // ──────────────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _loadAccounts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('registeredAccounts');
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAccounts(Map<String, dynamic> accounts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('registeredAccounts', jsonEncode(accounts));
    } catch (e) {
      debugPrint('Error saving accounts: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Chat history persistence
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> _saveChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Only persist completed user messages and completed AI responses
      final toSave = _messages
          .where((m) => m.status == MessageStatus.completed)
          .map((m) => {
                'id': m.id,
                'sender': m.sender,
                'senderName': m.senderName,
                'content': m.content,
                'timestamp': m.timestamp.toIso8601String(),
                'isUser': m.isUser,
                'modelColorValue': m.modelColor.value,
                'responseGroup': m.responseGroup,
              })
          .toList();
      final key = _userEmail.isNotEmpty ? 'chatHistory_$_userEmail' : 'chatHistory_guest';
      await prefs.setString(key, jsonEncode(toSave));
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  Future<void> _loadChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _userEmail.isNotEmpty ? 'chatHistory_$_userEmail' : 'chatHistory_guest';
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List<dynamic>;
      _messages.clear();
      for (final item in list) {
        _messages.add(ChatMessage(
          id: item['id'] as String,
          sender: item['sender'] as String,
          senderName: item['senderName'] as String,
          content: item['content'] as String,
          timestamp: DateTime.parse(item['timestamp'] as String),
          isUser: item['isUser'] as bool,
          status: MessageStatus.completed,
          modelColor: Color(item['modelColorValue'] as int),
          responseGroup: item['responseGroup'] as String,
        ));
      }
    } catch (e) {
      debugPrint('Error loading chat history: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Initialization
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
      _isOnboarded = prefs.getBool('isOnboarded') ?? false;
      _isGuest = prefs.getBool('isGuest') ?? false;
      _userName = prefs.getString('userName') ?? 'Elite Member';
      _apiKey = prefs.getString('apiKey') ?? '';
      _userEmail = prefs.getString('userEmail') ?? '';

      final models = prefs.getStringList('selectedModelIds');
      if (models != null && models.isNotEmpty) {
        _selectedModelIds = Set.from(models);
      }

      // Load persisted chat history for this session
      if (_isLoggedIn) {
        await _loadChatHistory();
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing: $e');
    }
  }

  Future<void> _saveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', _isLoggedIn);
      await prefs.setBool('isOnboarded', _isOnboarded);
      await prefs.setBool('isGuest', _isGuest);
      await prefs.setString('userName', _userName);
      await prefs.setString('apiKey', _apiKey);
      await prefs.setString('userEmail', _userEmail);
      await prefs.setStringList('selectedModelIds', _selectedModelIds.toList());
    } catch (e) {
      debugPrint('Error saving session: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Authentication
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns null on success, or an error string.
  Future<String?> signInWithEmail(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));

    final emailTrimmed = email.trim().toLowerCase();
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(emailTrimmed)) {
      return 'Please enter a valid email address.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    final accounts = await _loadAccounts();

    if (accounts.containsKey(emailTrimmed)) {
      // Existing account: validate password
      final user = Map<String, dynamic>.from(accounts[emailTrimmed] as Map);
      if (user['password'] != password) {
        return 'Incorrect password. Please try again.';
      }
      // Restore user state
      _isLoggedIn = true;
      _isGuest = false;
      _userEmail = emailTrimmed;
      _userName = (user['userName'] as String?) ?? 'User';
      _apiKey = (user['apiKey'] as String?) ?? '';
      _isOnboarded = (user['isOnboarded'] as bool?) ?? false;
      final savedModels = user['selectedModelIds'] as List<dynamic>?;
      if (savedModels != null && savedModels.isNotEmpty) {
        _selectedModelIds = Set.from(savedModels.cast<String>());
      }
    } else {
      // New account: register
      _isLoggedIn = true;
      _isGuest = false;
      _userEmail = emailTrimmed;
      _userName = 'User';
      _isOnboarded = false;
      accounts[emailTrimmed] = {
        'password': password,
        'userName': 'User',
        'apiKey': _apiKey,
        'selectedModelIds': _selectedModelIds.toList(),
        'isOnboarded': false,
      };
      await _saveAccounts(accounts);
    }

    await _saveSession();
    await _loadChatHistory();
    notifyListeners();
    return null;
  }

  Future<void> loginAsGuest() async {
    _isLoggedIn = true;
    _isGuest = true;
    _userEmail = 'guest@local';

    try {
      final prefs = await SharedPreferences.getInstance();
      final guestOnboarded = prefs.getBool('guestOnboarded') ?? false;
      if (guestOnboarded) {
        _isOnboarded = true;
        _userName = prefs.getString('guestName') ?? 'Guest';
        final savedModels = prefs.getStringList('guestModels');
        if (savedModels != null && savedModels.isNotEmpty) {
          _selectedModelIds = Set.from(savedModels);
        }
      } else {
        _isOnboarded = false;
        _userName = 'Guest';
      }
    } catch (_) {}

    await _saveSession();
    await _loadChatHistory();
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String name,
    required Set<String> defaultModels,
  }) async {
    if (name.trim().isNotEmpty) _userName = name.trim();
    if (defaultModels.isNotEmpty) _selectedModelIds = Set.from(defaultModels);
    _isOnboarded = true;

    try {
      if (_isGuest) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('guestOnboarded', true);
        await prefs.setString('guestName', _userName);
        await prefs.setStringList('guestModels', _selectedModelIds.toList());
      } else if (_userEmail.isNotEmpty) {
        final accounts = await _loadAccounts();
        final user = Map<String, dynamic>.from(
          (accounts[_userEmail] as Map?) ?? {},
        );
        user['userName'] = _userName;
        user['selectedModelIds'] = _selectedModelIds.toList();
        user['isOnboarded'] = true;
        user['apiKey'] = _apiKey;
        accounts[_userEmail] = user;
        await _saveAccounts(accounts);
      }
    } catch (e) {
      debugPrint('Error persisting onboarding: $e');
    }

    await _saveSession();
    notifyListeners();
  }

  Future<void> signOut() async {
    _isLoggedIn = false;
    _isOnboarded = false;
    _isGuest = false;
    _userEmail = '';
    _userName = 'Elite Member';
    _apiKey = '';
    _messages.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await prefs.setBool('isOnboarded', false);
      await prefs.setBool('isGuest', false);
      await prefs.setString('userEmail', '');
      await prefs.setString('userName', 'Elite Member');
      await prefs.setString('apiKey', '');
    } catch (_) {}

    notifyListeners();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Profile & Settings
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> updateProfile(String newName, int newAvatarIndex) async {
    if (newName.trim().isNotEmpty) _userName = newName.trim();
    _avatarIndex = newAvatarIndex;

    if (!_isGuest && _userEmail.isNotEmpty) {
      final accounts = await _loadAccounts();
      if (accounts.containsKey(_userEmail)) {
        (accounts[_userEmail] as Map)['userName'] = _userName;
        await _saveAccounts(accounts);
      }
    }
    await _saveSession();
    notifyListeners();
  }

  Future<void> updateDefaultModels(Set<String> modelIds) async {
    if (modelIds.isEmpty) return;
    _selectedModelIds = Set.from(modelIds);

    if (!_isGuest && _userEmail.isNotEmpty) {
      final accounts = await _loadAccounts();
      if (accounts.containsKey(_userEmail)) {
        (accounts[_userEmail] as Map)['selectedModelIds'] = _selectedModelIds.toList();
        await _saveAccounts(accounts);
      }
    }
    await _saveSession();
    notifyListeners();
  }

  Future<bool> changePassword(String currentPwd, String newPwd) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (_isGuest) return false;

    final accounts = await _loadAccounts();
    if (!accounts.containsKey(_userEmail)) return false;
    final user = Map<String, dynamic>.from(accounts[_userEmail] as Map);
    if (user['password'] != currentPwd) return false;

    user['password'] = newPwd;
    accounts[_userEmail] = user;
    await _saveAccounts(accounts);
    notifyListeners();
    return true;
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key.trim();

    if (!_isGuest && _userEmail.isNotEmpty) {
      final accounts = await _loadAccounts();
      if (accounts.containsKey(_userEmail)) {
        (accounts[_userEmail] as Map)['apiKey'] = _apiKey;
        await _saveAccounts(accounts);
      }
    }
    await _saveSession();
    notifyListeners();
  }

  Future<void> toggleModelSelection(String modelId) async {
    if (_selectedModelIds.contains(modelId)) {
      if (_selectedModelIds.length > 1) _selectedModelIds.remove(modelId);
    } else {
      _selectedModelIds.add(modelId);
    }
    await _saveSession();
    notifyListeners();
  }

  void setMode(String mode) {
    _activeMode = mode;
    notifyListeners();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Messaging
  // ──────────────────────────────────────────────────────────────────────────

  void clearChat() {
    _messages.clear();
    notifyListeners();
  }

  List<ChatMessage> get userPrompts => _messages.where((m) => m.isUser).toList();

  List<ChatMessage> getRepliesForGroup(String responseGroup) =>
      _messages.where((m) => !m.isUser && m.responseGroup == responseGroup).toList();

  List<Map<String, String>> getHistoryForModel(String modelId, String newPrompt) {
    final List<Map<String, String>> history = [];
    for (final msg in _messages) {
      if (msg.status == MessageStatus.typing || msg.status == MessageStatus.error) continue;
      if (msg.isUser) {
        history.add({'role': 'user', 'content': msg.content});
      } else if (msg.sender == modelId) {
        history.add({'role': 'assistant', 'content': msg.content});
      }
    }
    history.add({'role': 'user', 'content': newPrompt});
    return history;
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final promptGroupId = 'group_${DateTime.now().millisecondsSinceEpoch}';

    final userMsg = ChatMessage(
      id: 'msg_user_${DateTime.now().millisecondsSinceEpoch}',
      sender: 'user',
      senderName: _userName,
      content: text,
      timestamp: DateTime.now(),
      isUser: true,
      status: MessageStatus.completed,
      responseGroup: promptGroupId,
    );
    _messages.add(userMsg);
    notifyListeners();

    final activeModels = selectedModels;

    for (final model in activeModels) {
      final messageId = 'msg_${model.id}_${DateTime.now().millisecondsSinceEpoch}';

      final loadingMsg = ChatMessage(
        id: messageId,
        sender: model.id,
        senderName: model.name,
        content: '',
        timestamp: DateTime.now(),
        isUser: false,
        status: MessageStatus.typing,
        modelColor: model.color,
        responseGroup: promptGroupId,
      );
      _messages.add(loadingMsg);
      notifyListeners();

      // Build history *before* adding the loading message
      final history = getHistoryForModel(model.id, text);

      String accumulated = '';

      OpenRouterService.queryModelStream(
        apiKey: _apiKey,
        modelId: model.id,
        history: history,
      ).listen(
        (token) {
          accumulated += token;
          final idx = _messages.indexWhere((m) => m.id == messageId);
          if (idx != -1) {
            _messages[idx] = _messages[idx].copyWith(
              content: accumulated,
              status: MessageStatus.typing,
            );
            notifyListeners();
          }
        },
        onDone: () {
          final idx = _messages.indexWhere((m) => m.id == messageId);
          if (idx != -1) {
            _messages[idx] = _messages[idx].copyWith(
              content: accumulated.isEmpty ? '_(No response received)_' : accumulated,
              status: MessageStatus.completed,
            );
            notifyListeners();
          }
          _saveChatHistory();
        },
        onError: (error) {
          final idx = _messages.indexWhere((m) => m.id == messageId);
          if (idx != -1) {
            _messages[idx] = _messages[idx].copyWith(
              content: '⚠️ **Stream error:** $error',
              status: MessageStatus.error,
            );
            notifyListeners();
          }
        },
        cancelOnError: false,
      );
    }
  }

  void regenerateModelReply(String responseGroup, String modelId, String promptText) {
    _messages.removeWhere((m) => m.responseGroup == responseGroup && m.sender == modelId);

    final model = availableModels.firstWhere((m) => m.id == modelId);
    final messageId = 'msg_${model.id}_${DateTime.now().millisecondsSinceEpoch}';

    _messages.add(ChatMessage(
      id: messageId,
      sender: model.id,
      senderName: model.name,
      content: '',
      timestamp: DateTime.now(),
      isUser: false,
      status: MessageStatus.typing,
      modelColor: model.color,
      responseGroup: responseGroup,
    ));
    notifyListeners();

    final history = getHistoryForModel(model.id, promptText);
    String accumulated = '';

    OpenRouterService.queryModelStream(
      apiKey: _apiKey,
      modelId: model.id,
      history: history,
    ).listen(
      (token) {
        accumulated += token;
        final idx = _messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            content: accumulated,
            status: MessageStatus.typing,
          );
          notifyListeners();
        }
      },
      onDone: () {
        final idx = _messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            content: accumulated.isEmpty ? '_(No response received)_' : accumulated,
            status: MessageStatus.completed,
          );
          notifyListeners();
        }
        _saveChatHistory();
      },
      onError: (error) {
        final idx = _messages.indexWhere((m) => m.id == messageId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            content: '⚠️ **Stream error:** $error',
            status: MessageStatus.error,
          );
          notifyListeners();
        }
      },
      cancelOnError: false,
    );
  }
}
