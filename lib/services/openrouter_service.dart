import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/ai_model.dart';

class OpenRouterService {
  static const String baseUrl = 'https://openrouter.ai/api/v1/chat/completions';

  static Future<int> checkApiKeyStatus(String apiKey) async {
    if (apiKey.trim().isEmpty) return 200; // Treated as valid mock mode
    try {
      final response = await http.get(
        Uri.parse('https://openrouter.ai/api/v1/auth/key'),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      ).timeout(const Duration(seconds: 4));
      return response.statusCode;
    } catch (_) {
      return 500; // Connection/timeout error
    }
  }

  static Future<Set<String>> fetchOnlineModelIds({String? apiKey}) async {
    try {
      final Map<String, String> headers = {};
      if (apiKey != null && apiKey.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer $apiKey';
      }
      final response = await http.get(
        Uri.parse('https://openrouter.ai/api/v1/models'),
        headers: headers,
      ).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data.containsKey('data')) {
          final list = data['data'] as List;
          return list.map((m) => m['id']?.toString() ?? '').toSet();
        }
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  /// Sends a query to the dynamic OpenRouter API with full multi-turn conversation memory history.
  /// Properly intercepts JSON error payloads from the SSE stream and yields them as readable text.
  static Stream<String> queryModelStream({
    required String apiKey,
    required String modelId,
    required List<Map<String, dynamic>> history,
  }) async* {
    if (apiKey.trim().isEmpty) {
      // High-Fidelity Mock Mode using the latest prompt
      String latestText = '';
      if (history.isNotEmpty) {
        final content = history.last['content'];
        if (content is String) {
          latestText = content;
        } else if (content is List) {
          final textItem = content.firstWhere(
            (item) => item is Map && item['type'] == 'text',
            orElse: () => null,
          );
          if (textItem != null) {
            latestText = textItem['text']?.toString() ?? '';
          }
        }
      }
      yield* _generateMockStream(modelId, latestText);
      return;
    }

    http.Client? client;
    try {
      client = http.Client();
      final request = http.Request('POST', Uri.parse(baseUrl));
      request.headers.addAll({
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://shardai.app',
        'X-Title': 'Shard AI',
      });
      request.body = jsonEncode({
        'model': modelId,
        'messages': history,
        'stream': true,
      });

      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode == 200) {
        final stream = streamedResponse.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter());

        bool isThinking = false;
        await for (final line in stream) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) continue;

          // Support both "data: " and "data:" (without space)
          if (trimmed.startsWith('data:')) {
            final dataStr = trimmed.substring(trimmed.startsWith('data: ') ? 6 : 5).trim();
            if (dataStr == '[DONE]') {
              if (isThinking) {
                yield '</thinking>';
                isThinking = false;
              }
              break;
            }

            try {
              final json = jsonDecode(dataStr) as Map<String, dynamic>;

              // Intercept API-level error payloads embedded in the SSE stream
              if (json.containsKey('error')) {
                final err = json['error'];
                String errMsg = 'API Error';
                if (err is Map) {
                  errMsg = err['message']?.toString() ?? err.toString();
                } else {
                  errMsg = err.toString();
                }
                if (isThinking) {
                  yield '</thinking> ';
                  isThinking = false;
                }
                yield '⚠️ **Error:** $errMsg';
                return;
              }

              final choices = json['choices'] as List?;
              if (choices == null || choices.isEmpty) continue;

              final delta = choices[0]['delta'] as Map<String, dynamic>?;
              if (delta == null) continue;

              final String reasoning = (delta['reasoning'] ?? delta['reasoning_content'] ?? '').toString();
              final String token = (delta['content'] ?? '').toString();

              if (reasoning.isNotEmpty) {
                if (!isThinking) {
                  yield '<thinking>';
                  isThinking = true;
                }
                yield reasoning;
              } else if (token.isNotEmpty) {
                if (isThinking) {
                  yield '</thinking> ';
                  isThinking = false;
                }
                yield token;
              }
            } catch (e) {
              // Ignore partial JSON boundary chunks — common in SSE streams
              debugPrint('[SHARD DEBUG] SSE JSON parse error (could be partial chunk): $e');
            }
          }
        }
        if (isThinking) {
          yield '</thinking>';
        }
      } else {
        // Non-200 status: read the entire body for the error message
        final body = await streamedResponse.stream.bytesToString();
        String errorMsg = 'Status ${streamedResponse.statusCode}';
        try {
          final json = jsonDecode(body) as Map<String, dynamic>;
          final err = json['error'];
          if (err is Map) {
            errorMsg = err['message']?.toString() ?? errorMsg;
          } else if (json.containsKey('message')) {
            errorMsg = json['message'].toString();
          }
        } catch (_) {
          if (body.isNotEmpty && body.length < 500) {
            errorMsg = body;
          }
        }
        yield '⚠️ **OpenRouter Error (${streamedResponse.statusCode}):** $errorMsg';
      }
    } catch (e) {
      yield '⚠️ **Connection Error:** ${e.toString()}';
    } finally {
      client?.close();
    }
  }

  /// High-fidelity mock responses customized by model persona.
  /// Seamlessly includes simulated <thinking> blocks for reasoning models.
  static Stream<String> _generateMockStream(String modelId, String prompt) async* {
    final String responseText = _getPersonaResponse(modelId, prompt);
    final words = responseText.split(' ');

    // Smooth, realistic word-by-word streaming emission
    for (var i = 0; i < words.length; i++) {
      await Future.delayed(Duration(milliseconds: 30 + (i % 3) * 10));
      yield words[i] + (i < words.length - 1 ? ' ' : '');
    }
  }

  static String _getPersonaResponse(String modelId, String prompt) {
    final model = AIModel.availableModels.firstWhere((m) => m.id == modelId, orElse: () => AIModel.availableModels[0]);
    final lowerPrompt = prompt.toLowerCase();

    // Custom Thinking segment for reasoning engines
    String thinkingBlock = '';
    if (model.hasThinking) {
      thinkingBlock = '<thinking> [Initialization Process] Accessing specialized instruction vaults for $modelId... \n'
          'Analyzing prompt parameters: \'$prompt\'... \n'
          'Resolving variable dependencies... \n'
          'Formatting clean visual outputs with high response clarity... \n'
          'Finalizing conceptual alignment. </thinking> ';
    }

    if (modelId.contains('thinking') || modelId.contains('reasoning')) {
      if (lowerPrompt.contains('number') || lowerPrompt.contains('list')) {
        return '$thinkingBlock Here is a list of numbers as requested:\n\n'
            '1. **One** (Primary index)\n'
            '2. **Two** (Secondary node)\n'
            '3. **Three** (Crystalline axis)\n'
            '4. **Four** (Quantum dimension)\n'
            '5. **Five** (Peak logic node)';
      }
      return '$thinkingBlock System checks are complete. My thinking pipelines have resolved your query. I am online and ready to accelerate your cognitive workspace.';
    }

    // Coding models
    if (modelId.contains('coder') || modelId.contains('solidity')) {
      return '**${model.name} Code Console:**\n\n'
          '```dart\n'
          '// Optimized Async Protocol\n'
          'Future<void> accelerateWorkflow() async {\n'
          '  final result = await queryEngine();\n'
          '  print("Result: \$result");\n'
          '}\n'
          '```\n'
          'Compilation successful. Optimization level set to maximum.';
    }

    // Vision/OCR models
    if (modelId.contains('vl') || modelId.contains('ocr')) {
      return '**${model.name} Visual Analyzer:**\n\n'
          '- **Image State**: Static canvas layout verified.\n'
          '- **Text Extracted**: \'SHARD WORKSPACE - PRO EDITION\'\n'
          '- **Confidence Metric**: 99.8% precision under active rim lighting grids.';
    }

    // General models
    if (lowerPrompt.contains('market') || lowerPrompt.contains('luxury') || lowerPrompt.contains('trend')) {
      return '**${model.name} Trend Outlook:**\n\n'
          '1. **Cognitive Personalization**: AI is shifting from static chat to tailor-made visual and sensory narratives.\n'
          '2. **Prestige Security**: High-end houses leverage offline local devices ("Neural Vaults") to safeguard custom fitting and customer data.\n'
          '3. **Generative Bespoke Textiles**: Real-time generative weave structures are shrinking conceptual stages.';
    }

    return 'Hello! I am **${model.name}**, powered by the **${model.providerName}** intelligence engine. I am ready to process your concurrent instructions. How shall we collaborate today?';
  }
}
