import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:file_picker/file_picker.dart';
import 'package:mime/mime.dart';

class AiPage extends StatefulWidget {
  const AiPage({super.key});

  @override
  State<AiPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<AiPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];

  // simpan multiple file sementara
  List<PlatformFile> _selectedFiles = [];

  // 🔑 Ganti dengan API Key kamu
  final String _apiKey = "AIzaSyA1bKMdChGBGd5XmEvGNAdB0hi8HgJWe-U";

  // batas ukuran file (10 MB)
  final int maxFileSize = 10 * 1024 * 1024;

  // Gunakan model yang tersedia
  final String _modelName = 'gemini-2.5-flash'; // atau 'gemini-pro'

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty && _selectedFiles.isEmpty) return;

    final userMessage = _controller.text.trim();

    // Inisialisasi model
    final model = GenerativeModel(
      model: _modelName,
      apiKey: _apiKey,
    );

    // tampilkan ke UI dulu
    setState(() {
      String preview = userMessage;
      if (_selectedFiles.isNotEmpty) {
        preview += "\n📎 File: ${_selectedFiles.map((f) => f.name).join(', ')}";
      }
      _messages.add({"role": "user", "text": preview});
      _controller.clear();
    });

    _scrollToBottom();

    // siapkan konten untuk Gemini
    final contents = <Content>[];

    // Tambahkan teks jika ada
    if (userMessage.isNotEmpty) {
      contents.add(Content.text(userMessage));
    }

    // Tambahkan file jika ada
    for (var file in _selectedFiles) {
      try {
        final mimeType = lookupMimeType(file.path!) ?? "application/octet-stream";
        final bytes = file.bytes ?? await File(file.path!).readAsBytes();

        if (mimeType.startsWith('image/')) {
          contents.add(Content.multi([
            DataPart(mimeType, bytes),
          ]));
        } else {
          // Untuk file non-gambar, bisa ditambahkan sebagai teks atau diabaikan
          contents.add(Content.text("File: ${file.name}"));
        }
      } catch (e) {
        print("Error processing file ${file.name}: $e");
      }
    }

    try {
      final response = await model.generateContent(contents);
      final reply = response.text ?? "Tidak ada respons dari AI";

      setState(() {
        _messages.add({"role": "gemini", "text": reply});
        _selectedFiles.clear(); // reset file setelah terkirim
      });

      _scrollToBottom();
    } catch (e) {
      print("Error: $e");
      setState(() {
        _messages.add({
          "role": "gemini",
          "text": "⚠️ Error: ${e.toString()}\n\nPastikan:\n• API Key valid\n• Model tersedia\n• Koneksi internet stabil"
        });
      });
      _scrollToBottom();
    }
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'txt'],
      );

      if (result != null && result.files.isNotEmpty) {
        final newFiles = <PlatformFile>[];
        for (var file in result.files) {
          if (file.size > maxFileSize) {
            // lebih dari 10MB → tolak
            if (mounted) {
              setState(() {
                _messages.add({
                  "role": "gemini",
                  "text": "⚠️ File terlalu besar: ${file.name} (>10MB)"
                });
              });
            }
          } else {
            newFiles.add(file);
          }
        }

        if (mounted) {
          setState(() {
            _selectedFiles.addAll(newFiles);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({
            "role": "gemini",
            "text": "⚠️ Gagal pilih file: $e"
          });
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildMessage(Map<String, String> message) {
    final isUser = message["role"] == "user";
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser)
            const CircleAvatar(
              backgroundColor: Colors.blueAccent,
              child: Icon(Icons.smart_toy, color: Colors.white),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isUser ? Colors.blueAccent : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 0),
                  bottomRight: Radius.circular(isUser ? 0 : 16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  )
                ],
              ),
              child: Text(
                message["text"] ?? "",
                style: TextStyle(
                  color: isUser ? Colors.white : Colors.black87,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser)
            const CircleAvatar(
              backgroundColor: Colors.grey,
              child: Icon(Icons.person, color: Colors.white),
            ),
        ],
      ),
    );
  }

  Widget _buildFilePreview() {
    if (_selectedFiles.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _selectedFiles.map((file) {
          final mimeType = lookupMimeType(file.path ?? "") ?? "";
          final isImage = mimeType.startsWith("image/");

          return Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 200,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isImage && file.path != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        File(file.path!),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 40,
                            height: 40,
                            color: Colors.grey,
                            child: const Icon(Icons.error),
                          );
                        },
                      ),
                    )
                  else
                    const Icon(Icons.insert_drive_file,
                        size: 24, color: Colors.blueAccent),
                  const SizedBox(width: 6),

                  Flexible(
                    child: Text(
                      file.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Colors.red),
                    onPressed: () {
                      setState(() => _selectedFiles.remove(file));
                    },
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("OceanAI"),
        backgroundColor: Colors.blueAccent,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    "Mulai percakapan dengan OceanAI",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessage(_messages[index]);
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Column(
                children: [
                  _buildFilePreview(),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.attach_file,
                            color: Colors.blueAccent),
                        onPressed: _pickFile,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 5,
                          decoration: InputDecoration(
                            hintText: "Ketik pesan...",
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.blueAccent,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}