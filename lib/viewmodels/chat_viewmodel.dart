import 'package:flutter/material.dart';
import '../services/chat_service.dart';
import '../models/chat_model.dart';

class ChatViewModel extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  int _unreadChatCount = 0;

  int get unreadChatCount => _unreadChatCount;

  ChatViewModel() {
    _initUnreadChatCount();
  }

  void _initUnreadChatCount() {
    _chatService.getUnreadChatCount().listen((count) {
      _unreadChatCount = count;
      notifyListeners();
    });
  }

  // Tạo hoặc lấy cuộc hội thoại
  Future<String> getOrCreateConversation(String otherUserId) async {
    return await _chatService.getOrCreateConversation(otherUserId);
  }

  // Gửi tin nhắn
  Future<void> sendMessage(String conversationId, String content, String otherUserId) async {
    await _chatService.sendMessage(conversationId, content, otherUserId);
  }

  // Đánh dấu tin nhắn là đã xem
  Future<void> markMessagesAsSeen(String conversationId, List<String> messageIds) async {
    await _chatService.markMessagesAsSeen(conversationId, messageIds);
  }

  // Xóa tin nhắn
  Future<void> deleteMessage(String conversationId, String messageId) async {
    await _chatService.deleteMessage(conversationId, messageId);
  }

  // Xóa cuộc hội thoại
  Future<void> deleteConversation(String conversationId) async {
    await _chatService.deleteConversation(conversationId);
  }

  // Lấy danh sách cuộc hội thoại
  Stream<List<ConversationModel>> getConversations() {
    return _chatService.getConversations();
  }

  // Lấy danh sách tin nhắn
  Stream<List<MessageModel>> getMessages(String conversationId) {
    return _chatService.getMessages(conversationId);
  }
}
