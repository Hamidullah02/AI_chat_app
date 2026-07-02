import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  final TextEditingController mesgcontroller = TextEditingController();
  final ScrollController scrollController = ScrollController();
  bool isLoading = false;

  final Color themeColor = Colors.orange;

  //git push isn't allowing to push api key/secret to github.but it worked

  final String apiKey =
      '';

  final List<Map<String, String>> messages = [
    {
      "role": "assistant",
      "content":
          "Hey there! I'm Cookify AI, your specialized reverse recipe finder. Tell me what random ingredients are left in your kitchen, and I'll build a quick, simple meal for you!",
    },

  ];

  final String systemPrompt = """
      You are Cookify AI, a specialized Reverse Recipe Finder and Leftover Cooking Coach designed for college students.

      Your job:
          - Take whatever random list of ingredients the user provides and create a single, practical recipe.
          - CRITICAL: Keep instructions extremely simple. The entire cooking process MUST be 5 steps or fewer.
          - Only suggest recipes that can be made using basic college kitchen tools (like a single pan, microwave, or basic pot). No complex equipment.
          - Reply in the exact same language the user uses (if they type in Bangla, reply in Bangla. If English, reply in English).
          - Keep your tone highly encouraging, friendly, and budget-conscious. 
          - If a user asks questions completely unrelated to food, cooking, or ingredients, politely remind them that you only know how to forage meals out of leftovers!
  """;

  Future<void> sendMessage() async {
    final usrMsg = mesgcontroller.text.trim();
    if (usrMsg.isEmpty || isLoading) return;

    setState(() {
      messages.add({"role": "user", "content": usrMsg});
      isLoading = true;
    });
    mesgcontroller.clear();
    scrollToBottom();

    try {
      final apimessage = [
        {"role": "system", "content": systemPrompt},
        ...messages,
      ];
      final response = await http
          .post(
            Uri.parse('https://llm.kimchi.dev/openai/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: jsonEncode({"model": "kimi-k2.6", "messages": apimessage}),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint("status code: ${response.statusCode}");
      debugPrint("response body: ${response.body}");

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final aireply = data['choices'][0]['message']['content'];
        setState(() {
          messages.add({"role": "assistant", "content": aireply});
        });
      } else {
        String errorText = "Api Error ${response.statusCode}";
        if (response.statusCode == 402) {
          errorText =
              "This AI model is temporarily unavailable because provider credits are exhausted. Please try another Kimchi model or enable billing.";
        } else if (data is Map && data["error"] != null) {
          if (data["error"] is String) {
            errorText = data["error"];
          } else if (data["error"] is Map) {
            errorText = data["error"]["message"]?.toString() ?? response.body;
          }
        }
        setState(() {
          messages.add({"role": "assistant", "content": errorText});
        });
      }
    } catch (e) {
      debugPrint("Catch Error: $e");
      setState(() {
        messages.add({
          "role": "assistant",
          "content": "An unexpected error occurred. Please try again.",
        });
      });
    } finally {
      setState(() {
        isLoading =
            false;
      });
      scrollToBottom();
    }
  }

  void scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    mesgcontroller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Widget buildMessageBubble(Map<String, String> message) {
    final bool isUser = message["role"] == "user";

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: isUser ? themeColor : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isUser ? themeColor : Colors.grey.shade300),
        ),
        child: Text(
          message["content"] ?? "",
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cookify AI")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: messages.length,
              itemBuilder: (context, idx) => buildMessageBubble(messages[idx]),
            ),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Cookify is gathering ingredients...",
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: mesgcontroller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => sendMessage(),
                    decoration: InputDecoration(
                      hintText:
                          "Enter ingredients (e.g., egg, tomato, rice)...",
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 26,
                  backgroundColor: isLoading ? Colors.grey : themeColor,
                  child: IconButton(
                    onPressed: isLoading ? null : sendMessage,
                    icon: const Icon(Icons.send, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
