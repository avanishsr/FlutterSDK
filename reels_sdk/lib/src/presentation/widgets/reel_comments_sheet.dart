import 'package:flutter/material.dart';

import '../../core/models/comment_model.dart';

class ReelCommentsSheet extends StatefulWidget {
  const ReelCommentsSheet({
    super.key,
    required this.commentsLoader,
    required this.onSendComment,
  });

  final Future<ReelCommentsResponse> Function() commentsLoader;
  final Future<void> Function(String text) onSendComment;

  @override
  State<ReelCommentsSheet> createState() => _ReelCommentsSheetState();
}

class _ReelCommentsSheetState extends State<ReelCommentsSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = true;
  bool _isSubmitting = false;
  List<ReelComment> _comments = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final response = await widget.commentsLoader();
    if (!mounted) return;
    setState(() {
      _comments = response.comments;
      _isLoading = false;
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    await widget.onSendComment(text);
    _controller.clear();
    await _load();
    if (mounted) setState(() => _isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 480,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(height: 4, width: 32, color: Colors.black26),
            const SizedBox(height: 12),
            const Text('Comments',
                style: TextStyle(fontWeight: FontWeight.w600)),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _comments.length,
                      itemBuilder: (context, index) {
                        final item = _comments[index];
                        return ListTile(
                          leading: CircleAvatar(
                              child: Text(item.userName.characters.first
                                  .toUpperCase())),
                          title: Text(item.userName),
                          subtitle: Text(item.text),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration:
                          const InputDecoration(hintText: 'Write a comment'),
                    ),
                  ),
                  IconButton(onPressed: _send, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
