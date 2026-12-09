import 'package:flutter/material.dart';

import 'data.dart';
import 'screens/chat.dart';
import 'screens/details.dart';
import 'screens/matches.dart';
import 'screens/messages.dart';
import 'screens/new_report.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Opens the right screen when a phone notification is tapped.
/// [payload] is "chat:<chatId>" or "match:<reportId>".
void openFromNotification(String payload) {
  final context = navigatorKey.currentContext;
  final i = payload.indexOf(':');
  if (context == null || i < 0) return;
  final kind = payload.substring(0, i);
  final id = payload.substring(i + 1);
  if (kind == 'chat') {
    for (final c in store.conversations) {
      if (c.id == id) {
        openChat(context, c);
        return;
      }
    }
  } else if (kind == 'match') {
    for (final r in store.mine) {
      if (r.id == id) {
        openMatches(context, r);
        return;
      }
    }
  }
}

/// Currently selected bottom tab (0 Home, 1 Search, 2 My Reports,
/// 3 Notifications, 4 Profile).
final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

/// Search radius in km, shared by Home and Search.
final ValueNotifier<int> radiusKm = ValueNotifier<int>(5);

class SearchRequest {
  const SearchRequest({this.query = '', this.category});
  final String query;
  final String? category;
}

/// Set by Home to pre-fill the Search tab.
final ValueNotifier<SearchRequest?> searchRequest =
    ValueNotifier<SearchRequest?>(null);

void goToSearch({String query = '', String? category}) {
  searchRequest.value = SearchRequest(query: query, category: category);
  tabIndex.value = 1;
}

/// Closes any pushed screens and switches the bottom tab.
void goToTab(BuildContext context, int index) {
  Navigator.of(context).popUntil((route) => route.isFirst);
  tabIndex.value = index;
}

void openDetails(BuildContext context, Report report) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => DetailsScreen(report: report)),
  );
}

void openChat(BuildContext context, Conversation conversation) {
  store.openConversation(conversation);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatScreen(conversation: conversation),
    ),
  );
}

void openMatches(BuildContext context, Report report) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => MatchesScreen(report: report)),
  );
}

void openMessages(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const MessagesScreen()),
  );
}

void openNewReport(BuildContext context, {ReportType? type}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => NewReportScreen(initialType: type)),
  );
}
