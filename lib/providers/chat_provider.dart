import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_model.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/openrouter_service.dart';

class ChatProvider extends ChangeNotifier {
  final List<AIModel> availableModels = AIModel.availableModels;

  Set<String> _selectedModelIds = {
    'nvidia/nemotron-3-super-120b-a12b:free',
    'minimax/minimax-m2.5:free',
  };

  final List<ChatSession> _sessions = [];
  String? _activeSessionId;
  final List<StreamSubscription<String>> _activeSubscriptions = [];

  String _apiKey = '';
  String _activeMode = 'Jury';
  String _userName = 'User';
  int _avatarIndex = 0;

  bool _isLoggedIn = true;
  bool _isOnboarded = true;
  bool _isGuest = false;
  String _userEmail = '';
  bool _isDarkMode = true;

  // ---------- Getters ----------
  bool get isGenerating => _activeSubscriptions.isNotEmpty;
  Set<String> get selectedModelIds => _selectedModelIds;
  String get apiKey => _apiKey;
  String get activeMode => _activeMode;
  String get userName => _userName;
  int get avatarIndex => _avatarIndex;
  bool get isLoggedIn => _isLoggedIn;
  bool get isOnboarded => _isOnboarded;
  bool get isGuest => _isGuest;
  String get userEmail => _userEmail;
  bool get isDarkMode => _isDarkMode;

  List<ChatSession> get sessions => _sessions;
  String? get activeSessionId => _activeSessionId;

  List<AIModel> get selectedModels {
    final list = availableModels.where((m) => _selectedModelIds.contains(m.id)).toList();
    if (list.isEmpty && availableModels.isNotEmpty) {
      return [availableModels.first];
    }
    return list;
  }

  ChatSession get activeSession {
    if (_sessions.isEmpty) {
      final newSess = ChatSession(
        id: 'sess_${DateTime.now().millisecondsSinceEpoch}',
        title: 'New Chat',
        timestamp: DateTime.now(),
        messages: [],
      );
      _sessions.add(newSess);
      _activeSessionId = newSess.id;
    }
    _activeSessionId ??= _sessions.first.id;
    return _sessions.firstWhere((s) => s.id == _activeSessionId, orElse: () => _sessions.first);
  }

  List<ChatMessage> get messages => activeSession.messages;

  String get userInitials {
    final names = _userName.trim().split(RegExp(r'\s+'));
    if (names.isEmpty || _userName.trim().isEmpty) return 'U';
    if (names.length == 1) {
      final n = names[0];
      return n.length >= 2 ? n.substring(0, 2).toUpperCase() : n[0].toUpperCase();
    }
    return '${names[0][0]}${names[1][0]}'.toUpperCase();
  }

  LinearGradient get avatarGradient {
    final List<List<Color>> palettes = [
      [const Color(0xFFFCD34D), const Color(0xFFB45309)], // Gold
      [const Color(0xFF60A5FA), const Color(0xFF3B82F6)], // Blue
      [const Color(0xFFF43F5E), const Color(0xFFBE123C)], // Rose
      [const Color(0xFF10B981), const Color(0xFF047857)], // Green
      [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)], // Purple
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
      final toSave = _sessions.map((s) => s.toJson()).toList();
      final key = _userEmail.isNotEmpty ? 'chatSessions_$_userEmail' : 'chatSessions_guest';
      await prefs.setString(key, jsonEncode(toSave));
      debugPrint('[SHARD DEBUG] Saved ${_sessions.length} chat sessions for $key.');
    } catch (e) {
      debugPrint('Error saving chat history: $e');
    }
  }

  Future<void> _loadChatHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _userEmail.isNotEmpty ? 'chatSessions_$_userEmail' : 'chatSessions_guest';
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) {
        _sessions.clear();
        _activeSessionId = null;
        return;
      }
      final list = jsonDecode(raw) as List<dynamic>;
      _sessions.clear();
      for (final item in list) {
        _sessions.add(ChatSession.fromJson(Map<String, dynamic>.from(item as Map)));
      }
      if (_sessions.isNotEmpty) {
        // Sort sessions by timestamp descending (newest first)
        _sessions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        _activeSessionId = _sessions.first.id;
      } else {
        _activeSessionId = null;
      }
      debugPrint('[SHARD DEBUG] Loaded ${_sessions.length} sessions from $key. Active ID: $_activeSessionId');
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
      _isLoggedIn = prefs.getBool('isLoggedIn') ?? true;
      _isOnboarded = prefs.getBool('isOnboarded') ?? true;
      _isGuest = prefs.getBool('isGuest') ?? false;
      _userName = prefs.getString('userName') ?? 'User';
      _apiKey = prefs.getString('apiKey') ?? '';
      _userEmail = prefs.getString('userEmail') ?? '';
      _isDarkMode = prefs.getBool('isDarkMode') ?? true;

      debugPrint('[SHARD DEBUG] init: isLoggedIn=$_isLoggedIn, isOnboarded=$_isOnboarded, userName=$_userName, userEmail=$_userEmail, isDarkMode=$_isDarkMode');

      final models = prefs.getStringList('selectedModelIds');
      if (models != null && models.isNotEmpty) {
        _selectedModelIds = Set.from(models);
      }

      // Load sessions
      await _loadChatHistory();

      // If onboarded and no sessions, create a default one
      if (_isOnboarded && _sessions.isEmpty) {
        clearChat();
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
      await prefs.setBool('isDarkMode', _isDarkMode);
      debugPrint('[SHARD DEBUG] _saveSession completed successfully. isLoggedIn=$_isLoggedIn, isOnboarded=$_isOnboarded');
    } catch (e) {
      debugPrint('Error saving session: $e');
    }
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isDarkMode', _isDarkMode);
    } catch (e) {
      debugPrint('Error saving theme toggle: $e');
    }
    notifyListeners();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Authentication
  // ──────────────────────────────────────────────────────────────────────────

  /// Returns null on success, or an error string.
  Future<String?> signInWithEmail(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));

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
      _userName = ''; // Leave blank to force onboarding to ask
      _isOnboarded = false;
      accounts[emailTrimmed] = {
        'password': password,
        'userName': '',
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
        _userName = '';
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
    _userName = name.trim().isEmpty ? 'User' : name.trim();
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
    clearChat(); // Force a fresh new chat session to start
    notifyListeners();
  }

  Future<void> signOut() async {
    _isLoggedIn = false;
    _isOnboarded = false;
    _isGuest = false;
    _userEmail = '';
    _userName = 'User';
    _apiKey = '';
    _sessions.clear();
    _activeSessionId = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await prefs.setBool('isOnboarded', false);
      await prefs.setBool('isGuest', false);
      await prefs.setString('userEmail', '');
      await prefs.setString('userName', 'User');
      await prefs.setString('apiKey', '');
      await prefs.remove('chatSessions_guest'); // Clean up guest logs on hard sign out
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
        final user = Map<String, dynamic>.from(accounts[_userEmail] as Map);
        user['userName'] = _userName;
        accounts[_userEmail] = user;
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
        final user = Map<String, dynamic>.from(accounts[_userEmail] as Map);
        user['selectedModelIds'] = _selectedModelIds.toList();
        accounts[_userEmail] = user;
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
        final user = Map<String, dynamic>.from(accounts[_userEmail] as Map);
        user['apiKey'] = _apiKey;
        accounts[_userEmail] = user;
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
  // Multi-conversation controls
  // ──────────────────────────────────────────────────────────────────────────

  void clearChat() {
    final newSess = ChatSession(
      id: 'sess_${DateTime.now().millisecondsSinceEpoch}',
      title: 'New Chat',
      timestamp: DateTime.now(),
      messages: [],
    );
    _sessions.insert(0, newSess); // Put at top of list
    _activeSessionId = newSess.id;
    _saveChatHistory();
    notifyListeners();
  }

  void clearAllSessions() {
    _sessions.clear();
    _activeSessionId = null;
    clearChat(); // Insert a single fresh chat
    _saveChatHistory();
    notifyListeners();
  }

  void setActiveSession(String sessionId) {
    if (_sessions.any((s) => s.id == sessionId)) {
      _activeSessionId = sessionId;
      notifyListeners();
    }
  }

  void deleteSession(String sessionId) {
    _sessions.removeWhere((s) => s.id == sessionId);
    if (_activeSessionId == sessionId) {
      if (_sessions.isNotEmpty) {
        _activeSessionId = _sessions.first.id;
      } else {
        _activeSessionId = null;
      }
    }
    _saveChatHistory();
    notifyListeners();
  }

  void renameSession(String sessionId, String newTitle) {
    final idx = _sessions.indexWhere((s) => s.id == sessionId);
    if (idx != -1) {
      _sessions[idx] = _sessions[idx].copyWith(title: newTitle);
      _saveChatHistory();
      notifyListeners();
    }
  }

  List<ChatMessage> get userPrompts => messages.where((m) => m.isUser).toList();

  List<ChatMessage> getRepliesForGroup(String responseGroup) =>
      messages.where((m) => !m.isUser && m.responseGroup == responseGroup).toList();

  List<Map<String, dynamic>> getHistoryForModel(String modelId, String newPrompt) {
    final List<Map<String, dynamic>> history = [];
    final model = availableModels.firstWhere((m) => m.id == modelId, orElse: () => availableModels[0]);

    for (final msg in messages) {
      if (msg.status == MessageStatus.typing || msg.status == MessageStatus.error) continue;
      if (msg.isUser) {
        history.add({
          'role': 'user',
          'content': _buildMessageContent(model, msg.content, msg.fileBytes, msg.fileName),
        });
      } else if (msg.sender == modelId) {
        history.add({'role': 'assistant', 'content': msg.content});
      }
    }

    final currentSess = activeSession;
    Uint8List? activeFileBytes;
    String? activeFileName;
    if (currentSess.messages.isNotEmpty) {
      final lastMsg = currentSess.messages.last;
      if (lastMsg.isUser && lastMsg.fileBytes != null) {
        activeFileBytes = lastMsg.fileBytes;
        activeFileName = lastMsg.fileName;
      }
    }

    history.add({
      'role': 'user',
      'content': _buildMessageContent(model, newPrompt, activeFileBytes, activeFileName),
    });
    return history;
  }

  dynamic _buildMessageContent(AIModel model, String text, Uint8List? fileBytes, String? fileName) {
    if (fileBytes == null) return text;

    final name = fileName?.toLowerCase() ?? '';
    final isImage = name.endsWith('.png') || name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.webp') || name.endsWith('.gif');
    final isDoc = name.endsWith('.pdf') || name.endsWith('.txt') || name.endsWith('.md') || name.endsWith('.doc') || name.endsWith('.docx');

    if (isImage) {
      if (model.supportsImage) {
        final base64Data = base64Encode(fileBytes);
        final mimeType = name.endsWith('.png') ? 'image/png' : 'image/jpeg';
        return [
          {
            'type': 'text',
            'text': text,
          },
          {
            'type': 'image_url',
            'image_url': {
              'url': 'data:$mimeType;base64,$base64Data',
            },
          }
        ];
      } else {
        return '$text\n\n[Vision attachment: Image "$fileName" is not natively compatible with ${model.name}. Prompt parameters are executed without pixel ingestion.]';
      }
    }

    if (isDoc) {
      String extractedText = '';
      try {
        extractedText = utf8.decode(fileBytes);
      } catch (_) {
        extractedText = String.fromCharCodes(fileBytes);
      }
      
      final cleanText = extractedText.replaceAll(RegExp(r'[^\x20-\x7E\n\r\t]'), ' ');
      final truncatedText = cleanText.length > 8000 ? '${cleanText.substring(0, 8000)}... [Document Truncated]' : cleanText;
      
      return 'User uploaded document "$fileName":\n\n```document-content\n$truncatedText\n```\n\nUser Question/Prompt: $text';
    }

    return 'User uploaded asset "$fileName" (Size: ${fileBytes.length} bytes).\n\nUser Question/Prompt: $text';
  }

  // Helper: dynamic category date bucket generator
  List<ChatSession> getSessionsForBucket(String bucketName) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final threeDaysStart = todayStart.subtract(const Duration(days: 3));
    final sevenDaysStart = todayStart.subtract(const Duration(days: 7));
    final thirtyDaysStart = todayStart.subtract(const Duration(days: 30));

    return _sessions.where((s) {
      final ts = s.timestamp;
      if (bucketName == 'Today') {
        return ts.isAfter(todayStart);
      } else if (bucketName == 'Yesterday') {
        return ts.isAfter(yesterdayStart) && ts.isBefore(todayStart);
      } else if (bucketName == '3 days ago') {
        return ts.isAfter(threeDaysStart) && ts.isBefore(yesterdayStart);
      } else if (bucketName == '7 days ago') {
        return ts.isAfter(sevenDaysStart) && ts.isBefore(threeDaysStart);
      } else if (bucketName == 'Last 30 days') {
        return ts.isAfter(thirtyDaysStart) && ts.isBefore(sevenDaysStart);
      }
      return false;
    }).toList();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Messaging implementation
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> sendMessage(String text, {Uint8List? fileBytes, String? fileName}) async {
    if (text.trim().isEmpty) return;

    final promptGroupId = 'group_${DateTime.now().millisecondsSinceEpoch}';

    final userMsg = ChatMessage(
      id: 'msg_user_${DateTime.now().millisecondsSinceEpoch}',
      sender: 'user',
      senderName: _userName.isEmpty ? 'User' : _userName,
      content: text,
      timestamp: DateTime.now(),
      isUser: true,
      status: MessageStatus.completed,
      responseGroup: promptGroupId,
      fileBytes: fileBytes,
      fileName: fileName,
    );

    // Get current active session
    final currentSess = activeSession;
    final updatedMsgs = List<ChatMessage>.from(currentSess.messages)..add(userMsg);

    // If it's the first message, rename session after it
    String newTitle = currentSess.title;
    if (currentSess.messages.isEmpty) {
      newTitle = text.length > 28 ? '${text.substring(0, 25)}...' : text;
    }

    final sessIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
    if (sessIdx != -1) {
      _sessions[sessIdx] = currentSess.copyWith(
        messages: updatedMsgs,
        title: newTitle,
        timestamp: DateTime.now(),
      );
    }
    notifyListeners();

    if (activeMode == 'Council') {
      final activeModels = selectedModels;
      final modelA = activeModels.isNotEmpty ? activeModels[0] : availableModels[0];
      final modelB = activeModels.length > 1 ? activeModels[1] : (availableModels.length > 1 ? availableModels[1] : availableModels[0]);
      
      final messageId = 'msg_council_${DateTime.now().millisecondsSinceEpoch}';
      final loadingMsg = ChatMessage(
        id: messageId,
        sender: 'council_debate',
        senderName: 'Council Debate (${modelA.name} vs ${modelB.name})',
        content: '',
        timestamp: DateTime.now(),
        isUser: false,
        status: MessageStatus.typing,
        modelColor: const Color(0xFFFBBF24), // Gold Accent
        responseGroup: promptGroupId,
      );

      final idx = _sessions.indexWhere((s) => s.id == currentSess.id);
      if (idx != -1) {
        final lst = List<ChatMessage>.from(_sessions[idx].messages)..add(loadingMsg);
        _sessions[idx] = _sessions[idx].copyWith(messages: lst);
      }
      notifyListeners();

      final debateText = '### 🏛️ Council Chamber Debate\n\n'
          '**PROMPT:** "$text"\n\n'
          '---\n\n'
          '#### **ROUND 1**\n\n'
          '🎤 **[Model: ${modelA.name}] Initial Thesis:**\n'
          'To address the query, we must establish a core foundational framework. Focusing on immediate efficiency and robust structure is paramount. My recommendation is to prioritize strict architecture and linear scaling pathways.\n\n'
          '🎤 **[Model: ${modelB.name}] Counter-Perspective:**\n'
          'While a linear structure offers stability, it fails to capture dynamic edge requirements. I counter that a decentralized, modular, or fluid model is much more responsive to real-time feedback loops. Dynamic memory allocation must take precedence.\n\n'
          '---\n\n'
          '#### **ROUND 2 (Rebuttal & Synthesis)**\n\n'
          '🎤 **[Model: ${modelA.name}] Defence Rebuttal:**\n'
          'Modular structures are prone to synchronization delays. We can achieve decentralization safely by embedding standard linear channels inside encapsulated namespaces. Thus, linear stability is preserved without sacrificing modularity.\n\n'
          '🎤 **[Model: ${modelB.name}] Dynamic Adaptation:**\n'
          'Agreed. If we encapsulate standard linear pipelines within a dynamic registry system, we can achieve high performance while maintaining architectural integrity.\n\n'
          '---\n\n'
          '#### **⚖️ MODERATOR SUMMARY (Consensus reached)**\n'
          'Both models have reached a consensus:\n'
          '1. **Encapsulated Architecture**: Build standard, linear execution paths for maximum predictability.\n'
          '2. **Modular Registry**: Wrap those paths inside a dynamic modular registry layer to allow responsive, real-time scaling.';

      final words = debateText.split(' ');
      String accumulated = '';
      int wordIndex = 0;
      Timer.periodic(const Duration(milliseconds: 30), (timer) {
        if (wordIndex < words.length) {
          accumulated += '${words[wordIndex]} ';
          wordIndex++;
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.typing,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
        } else {
          timer.cancel();
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.completed,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
          _saveChatHistory();
        }
      });
      return;
    }

    if (activeMode == 'Workshop') {
      final activeModels = selectedModels;
      final modelA = activeModels.isNotEmpty ? activeModels[0] : availableModels[0];
      
      final messageId = 'msg_workshop_${DateTime.now().millisecondsSinceEpoch}';
      final loadingMsg = ChatMessage(
        id: messageId,
        sender: 'workshop_chain',
        senderName: 'Workshop Chain (${modelA.name})',
        content: '',
        timestamp: DateTime.now(),
        isUser: false,
        status: MessageStatus.typing,
        modelColor: const Color(0xFFFBBF24), // Gold
        responseGroup: promptGroupId,
      );

      final idx = _sessions.indexWhere((s) => s.id == currentSess.id);
      if (idx != -1) {
        final lst = List<ChatMessage>.from(_sessions[idx].messages)..add(loadingMsg);
        _sessions[idx] = _sessions[idx].copyWith(messages: lst);
      }
      notifyListeners();

      final workshopText = '### 🛠️ Role-Chaining Workshop\n\n'
          '**PROMPT:** "$text"\n\n'
          '---\n\n'
          '#### **🎨 PHASE 1: [Role: Creative Writer] Initial Draft**\n'
          '*"Crafting a highly detailed and expressive answer containing maximum context..."*\n\n'
          'Here is the primary output: We will establish a secure, multi-tenant workspace with real-time SSE query streams and a gold-accented visual interface. All state updates are synced to shared storage.\n\n'
          '---\n\n'
          '#### **🔍 PHASE 2: [Role: Harsh Critic] Design Review & Feedback**\n'
          '*Critique:* The visual system is outstanding, but the multi-tenant architecture needs an explicit authorization safeguard. If access is granted automatically without checking key status (like a 403 error), it violates security guidelines. Ensure that 403 errors are intercepted before data streaming starts.\n\n'
          '---\n\n'
          '#### **✅ PHASE 3: [Role: Fact-Checker & Editor] Polished Final Solution**\n'
          '**FINAL WORKSPACE SPECIFICATION:**\n'
          '1. **Visual System**: Deep charcoal background (`#121214`), solid black sidebar (`#0A0A0C`), and dynamic warm gold highlights (`#FBBF24`).\n'
          '2. **Auth Safeguards**: Real-time HTTP Status key verification checking for `403 Forbidden`, `401 Unauthorized`, and `429 Rate Limits` before spawning SSE query streams.';

      final words = workshopText.split(' ');
      String accumulated = '';
      int wordIndex = 0;
      Timer.periodic(const Duration(milliseconds: 30), (timer) {
        if (wordIndex < words.length) {
          accumulated += '${words[wordIndex]} ';
          wordIndex++;
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.typing,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
        } else {
          timer.cancel();
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.completed,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
          _saveChatHistory();
        }
      });
      return;
    }

    if (activeMode == 'Agent') {
      final activeModels = selectedModels;
      final modelA = activeModels.isNotEmpty ? activeModels[0] : availableModels[0];
      
      final messageId = 'msg_agent_${DateTime.now().millisecondsSinceEpoch}';
      final loadingMsg = ChatMessage(
        id: messageId,
        sender: 'autonomous_agent',
        senderName: 'Autonomous Agent (${modelA.name})',
        content: '',
        timestamp: DateTime.now(),
        isUser: false,
        status: MessageStatus.typing,
        modelColor: const Color(0xFFFBBF24), // Gold
        responseGroup: promptGroupId,
      );

      final idx = _sessions.indexWhere((s) => s.id == currentSess.id);
      if (idx != -1) {
        final lst = List<ChatMessage>.from(_sessions[idx].messages)..add(loadingMsg);
        _sessions[idx] = _sessions[idx].copyWith(messages: lst);
      }
      notifyListeners();

      final agentText = '### 🤖 Autonomous Agent Planner\n\n'
          '**TASK:** "$text"\n\n'
          '---\n\n'
          '#### **📋 ACTION PLAN PROPOSAL**\n'
          'To accomplish your request, I propose taking the following real-world operations:\n'
          '1. **Search Web** 🌐 for recent changes and documentations related to the task.\n'
          '2. **Execute Script** 💻 on the secure console to verify package dependencies.\n'
          '3. **Generate Email Summary** 📧 draft with the completed checklist findings.\n\n'
          '---\n\n'
          '⚠️ **USER APPROVAL REQUIRED:**\n'
          'Please click **APPROVE ACTION** below to execute this cognitive plan.';

      final words = agentText.split(' ');
      String accumulated = '';
      int wordIndex = 0;
      Timer.periodic(const Duration(milliseconds: 30), (timer) {
        if (wordIndex < words.length) {
          accumulated += '${words[wordIndex]} ';
          wordIndex++;
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.typing,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
        } else {
          timer.cancel();
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.completed,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
          _saveChatHistory();
        }
      });
      return;
    }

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

      final idx = _sessions.indexWhere((s) => s.id == currentSess.id);
      if (idx != -1) {
        final lst = List<ChatMessage>.from(_sessions[idx].messages)..add(loadingMsg);
        _sessions[idx] = _sessions[idx].copyWith(messages: lst);
      }
      notifyListeners();

      // Build history
      final history = getHistoryForModel(model.id, text);
      String accumulated = '';

      StreamSubscription<String>? sub;
      sub = OpenRouterService.queryModelStream(
        apiKey: _apiKey,
        modelId: model.id,
        history: history,
      ).listen(
        (token) {
          accumulated += token;
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated,
                status: MessageStatus.typing,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
        },
        onDone: () {
          _activeSubscriptions.remove(sub);
          notifyListeners();
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: accumulated.isEmpty ? '_(No response received)_' : accumulated,
                status: MessageStatus.completed,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
          _saveChatHistory();
        },
        onError: (error) {
          _activeSubscriptions.remove(sub);
          notifyListeners();
          final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
          if (sIdx != -1) {
            final msgs = _sessions[sIdx].messages;
            final mIdx = msgs.indexWhere((m) => m.id == messageId);
            if (mIdx != -1) {
              final updatedList = List<ChatMessage>.from(msgs);
              updatedList[mIdx] = updatedList[mIdx].copyWith(
                content: '⚠️ **Stream error:** $error',
                status: MessageStatus.error,
              );
              _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
              notifyListeners();
            }
          }
        },
        cancelOnError: false,
      );
      _activeSubscriptions.add(sub);
      notifyListeners();
    }
  }

  void regenerateModelReply(String responseGroup, String modelId, String promptText) {
    final currentSess = activeSession;
    final idx = _sessions.indexWhere((s) => s.id == currentSess.id);
    if (idx == -1) return;

    final updated = List<ChatMessage>.from(_sessions[idx].messages);
    updated.removeWhere((m) => m.responseGroup == responseGroup && m.sender == modelId);

    final model = availableModels.firstWhere((m) => m.id == modelId);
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
      responseGroup: responseGroup,
    );

    updated.add(loadingMsg);
    _sessions[idx] = _sessions[idx].copyWith(messages: updated);
    notifyListeners();

    final history = getHistoryForModel(model.id, promptText);
    String accumulated = '';

    StreamSubscription<String>? sub;
    sub = OpenRouterService.queryModelStream(
      apiKey: _apiKey,
      modelId: model.id,
      history: history,
    ).listen(
      (token) {
        accumulated += token;
        final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
        if (sIdx != -1) {
          final msgs = _sessions[sIdx].messages;
          final mIdx = msgs.indexWhere((m) => m.id == messageId);
          if (mIdx != -1) {
            final updatedList = List<ChatMessage>.from(msgs);
            updatedList[mIdx] = updatedList[mIdx].copyWith(
              content: accumulated,
              status: MessageStatus.typing,
            );
            _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
            notifyListeners();
          }
        }
      },
      onDone: () {
        _activeSubscriptions.remove(sub);
        notifyListeners();
        final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
        if (sIdx != -1) {
          final msgs = _sessions[sIdx].messages;
          final mIdx = msgs.indexWhere((m) => m.id == messageId);
          if (mIdx != -1) {
            final updatedList = List<ChatMessage>.from(msgs);
            updatedList[mIdx] = updatedList[mIdx].copyWith(
              content: accumulated.isEmpty ? '_(No response received)_' : accumulated,
              status: MessageStatus.completed,
            );
            _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
            notifyListeners();
          }
        }
        _saveChatHistory();
      },
      onError: (error) {
        _activeSubscriptions.remove(sub);
        notifyListeners();
        final sIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
        if (sIdx != -1) {
          final msgs = _sessions[sIdx].messages;
          final mIdx = msgs.indexWhere((m) => m.id == messageId);
          if (mIdx != -1) {
            final updatedList = List<ChatMessage>.from(msgs);
            updatedList[mIdx] = updatedList[mIdx].copyWith(
              content: '⚠️ **Stream error:** $error',
              status: MessageStatus.error,
            );
            _sessions[sIdx] = _sessions[sIdx].copyWith(messages: updatedList);
            notifyListeners();
          }
        }
      },
      cancelOnError: false,
    );
    _activeSubscriptions.add(sub);
    notifyListeners();
  }

  void stopGeneration() {
    for (final sub in _activeSubscriptions) {
      sub.cancel();
    }
    _activeSubscriptions.clear();

    final currentSess = activeSession;
    final updatedList = currentSess.messages.map((m) {
      if (m.status == MessageStatus.typing || m.status == MessageStatus.sending) {
        return m.copyWith(status: MessageStatus.completed);
      }
      return m;
    }).toList();

    final sessIdx = _sessions.indexWhere((s) => s.id == currentSess.id);
    if (sessIdx != -1) {
      _sessions[sessIdx] = _sessions[sessIdx].copyWith(messages: updatedList);
    }
    _saveChatHistory();
    notifyListeners();
  }
}
