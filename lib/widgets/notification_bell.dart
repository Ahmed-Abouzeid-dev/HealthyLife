import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../screens/notifications/notifications_inbox_screen.dart';
import '../services/notifications/notification_bell_state.dart';

/// The bell that opens the inbox, with the number of unread notifications on
/// its corner. Nothing is drawn when there is nothing unread, so a quiet
/// account has a plain bell.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    required this.unreadCount,
    required this.onPressed,
    this.color,
  });

  final int unreadCount;
  final VoidCallback? onPressed;

  /// The icon colour. Left out, it is the body text colour; a screen with a
  /// coloured bar of its own passes the colour it draws there.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final AppPalette palette = appPalette;
    final String label = unreadCount > 9 ? '9+' : '$unreadCount';
    return IconButton(
      tooltip: tr(context, 'notifications'),
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Icon(
            Icons.notifications_none_rounded,
            color: color ?? palette.text,
            size: 27,
          ),
          if (unreadCount > 0)
            PositionedDirectional(
              top: -6,
              start: 12,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 0),
                decoration: BoxDecoration(
                  color: palette.red,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: palette.background, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The bell a header carries: it shows the shared unread count and opens the
/// inbox.
///
/// The shared top bar draws one of these on every screen, so a screen never
/// wires its own bell and every screen shows the same number.
class NotificationBellAction extends StatelessWidget {
  const NotificationBellAction({super.key, this.color});

  /// The icon colour, for a header that draws on its own colour.
  final Color? color;

  Future<void> _open(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsInboxScreen(
          repository: NotificationBellState.instance.repository,
        ),
      ),
    );
    // Rows read inside the inbox change the count, so read it again.
    await NotificationBellState.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NotificationBellState.instance.unread,
      builder: (context, count, _) => NotificationBellButton(
        unreadCount: count,
        color: color,
        onPressed: () => _open(context),
      ),
    );
  }
}
