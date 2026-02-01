import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../config/routes/app_router.dart';

/// Service for handling deep link navigation from notifications
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  /// Handle navigation from notification data.
  /// Hỗ trợ hai format: actionType/actionId (backend Mate Social) hoặc type/object_id (format khác).
  /// Ví dụ: tin nhắn chat → actionType=chat, actionId=conversationId → mở trang chat.
  void handleNotificationNavigation(Map<String, dynamic> data) {
    debugPrint('DeepLinkService.handleNotificationNavigation called with: $data');
    
    String? actionType =
        (data['actionType'] ?? data['type']) as String?;
    String? actionId =
        (data['actionId'] ?? data['object_id']) as String?;

    // Fallback cho chat: payload có thể chỉ có conversationId (từ FCM data)
    if ((actionType == null || actionType.isEmpty) &&
        (data['conversationId'] != null &&
            data['conversationId'].toString().trim().isNotEmpty)) {
      actionType = 'chat';
      actionId ??= data['conversationId'].toString();
    }

    debugPrint('Deep link navigation: type=$actionType, id=$actionId');

    final router = AppRouter.router;

    switch (actionType) {
      case 'booking':
        if (actionId != null && actionId.isNotEmpty) {
          _navigateToBookingDetail(router, actionId);
        }
        break;

      case 'chat':
        if (actionId != null && actionId.isNotEmpty) {
          _navigateToChat(router, actionId);
        }
        break;

      case 'wallet':
        _navigateToWallet(router);
        break;

      case 'profile':
        if (actionId != null && actionId.isNotEmpty) {
          _navigateToPartnerProfile(router, actionId);
        }
        break;

      case 'review':
        if (actionId != null && actionId.isNotEmpty) {
          _navigateToReview(router, actionId);
        }
        break;

      case 'safety':
        _navigateToSafety(router);
        break;

      default:
        // Navigate to notifications page as fallback
        _navigateToNotifications(router);
        break;
    }
  }

  void _navigateToBookingDetail(GoRouter router, String bookingId) {
    try {
      debugPrint('Navigating to booking: /booking/$bookingId');
      router.push('/booking/$bookingId');
    } catch (e) {
      debugPrint('Failed to navigate to booking: $e');
    }
  }

  void _navigateToChat(GoRouter router, String conversationId) {
    try {
      debugPrint('Navigating to chat: /chat/$conversationId');
      router.push('/chat/$conversationId');
    } catch (e) {
      debugPrint('Failed to navigate to chat: $e');
    }
  }

  void _navigateToWallet(GoRouter router) {
    try {
      debugPrint('Navigating to wallet: /wallet');
      router.push('/wallet');
    } catch (e) {
      debugPrint('Failed to navigate to wallet: $e');
    }
  }

  void _navigateToPartnerProfile(GoRouter router, String partnerId) {
    try {
      router.push('/partner/$partnerId');
    } catch (e) {
      debugPrint('Failed to navigate to partner profile: $e');
    }
  }

  void _navigateToReview(GoRouter router, String bookingId) {
    try {
      router.push('/booking/$bookingId/review');
    } catch (e) {
      debugPrint('Failed to navigate to review: $e');
    }
  }

  void _navigateToSafety(GoRouter router) {
    try {
      router.push('/sos');
    } catch (e) {
      debugPrint('Failed to navigate to safety: $e');
    }
  }

  void _navigateToNotifications(GoRouter router) {
    try {
      router.push('/notifications');
    } catch (e) {
      debugPrint('Failed to navigate to notifications: $e');
    }
  }
}
