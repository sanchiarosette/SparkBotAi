import 'dart:convert';
import 'package:dart_openai/dart_openai.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:velocity_x/velocity_x.dart';

import 'chatmessage.dart';
import 'threedots.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen(
      {super.key, required this.onThemeToggle, required this.isDarkMode});

  final VoidCallback onThemeToggle;
  final bool isDarkMode;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<AnimatedListState> _listKey = GlobalKey();
  final SpeechToText _speechToText = SpeechToText();
  List<ChatMessage> _messages = [];
  bool _isListening = false;

  bool _isTyping = false;

  @override
  void initState() {
    const apiKey = "YOUR_API_KEY_HERE"; // Replace with your actual Groq API key
    OpenAI.apiKey = apiKey;
    OpenAI.baseUrl = "https://api.groq.com/openai";
    _loadMessages();
    _speechToText.initialize();
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final messagesJson = prefs.getStringList('messages') ?? [];
    setState(() {
      _messages.clear();
      _messages.addAll(
          messagesJson.map((json) => ChatMessage.fromJson(jsonDecode(json))));
    });
  }

  Future<void> _saveMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final messagesJson =
        _messages.map((msg) => jsonEncode(msg.toJson())).toList();
    await prefs.setStringList('messages', messagesJson);
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _controller.text = result.recognizedWords;
          });
        },
      );
      if (available) {
        setState(() {
          _isListening = true;
        });
      }
    } else {
      _speechToText.stop();
      setState(() {
        _isListening = false;
      });
    }
  }

  // Link for api - https://beta.openai.com/account/api-keys

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;
    ChatMessage message = ChatMessage(
      text: _controller.text,
      sender: "user",
      isImage: false,
      time: DateTime.now(),
    );

    _messages.insert(0, message);
    _listKey.currentState?.insertItem(0);
    _saveMessages();
    setState(() {
      _isTyping = true;
    });
    _controller.clear();

    try {
      final chatCompletion = await OpenAI.instance.chat.create(
        model: "llama-3.1-8b-instant",
        messages: [
          OpenAIChatCompletionChoiceMessageModel(
            content: [
              OpenAIChatCompletionChoiceMessageContentItemModel.text(
                  message.text),
            ],
            role: OpenAIChatMessageRole.user,
          ),
        ],
      );
      final response =
          chatCompletion.choices.first.message.content?.first.text ??
              'No response';
      Vx.log(response);
      insertNewData(response, isImage: false);
    } catch (e) {
      Vx.log("Error: $e");
      insertNewData("Error: $e", isImage: false);
    }
  }

  void insertNewData(String response, {bool isImage = false}) {
    // Remove asterisks from the response
    String cleanedResponse = response.replaceAll('*', '');
    ChatMessage botMessage = ChatMessage(
      text: cleanedResponse,
      sender: "bot",
      isImage: isImage,
      time: DateTime.now(),
    );

    setState(() {
      _isTyping = false;
    });
    _messages.insert(0, botMessage);
    _listKey.currentState?.insertItem(0);
    _saveMessages();
  }

  Widget _buildTextComposer() {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          children: [
            ElevatedButton(
              onPressed: () {
                _controller.text = "Hello";
                _sendMessage();
              },
              child: const Text("Hello"),
            ),
            ElevatedButton(
              onPressed: () {
                _controller.text = "Tell me a joke";
                _sendMessage();
              },
              child: const Text("Tell me a joke"),
            ),
            ElevatedButton(
              onPressed: () {
                _controller.text = "How are you?";
                _sendMessage();
              },
              child: const Text("How are you?"),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (value) => _sendMessage(),
                decoration:
                    const InputDecoration.collapsed(hintText: "Ask anything"),
              ),
            ),
            IconButton(
              icon: Icon(_isListening ? Icons.mic_off : Icons.mic),
              onPressed: _listen,
            ),
            IconButton(
              icon: const Icon(Icons.send),
              onPressed: () => _sendMessage(),
            ),
          ],
        ),
      ],
    ).px16();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text("Sparkbot AI"),
          leading: const Icon(Icons.smart_toy),
          actions: [
            IconButton(
              icon:
                  Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.onThemeToggle,
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Flexible(
                  child: AnimatedList(
                key: _listKey,
                reverse: true,
                padding: Vx.m8,
                initialItemCount: _messages.length,
                itemBuilder: (context, index, animation) {
                  return SizeTransition(
                    sizeFactor: animation,
                    child: _messages[index],
                  );
                },
              )),
              if (_isTyping) const ThreeDots(),
              const Divider(
                height: 1.0,
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.cardColor,
                ),
                child: _buildTextComposer(),
              )
            ],
          ),
        ));
  }
}
