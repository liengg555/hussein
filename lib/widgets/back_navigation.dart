import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Sleek curved Back Arrow button usable in headers, sheets, dialogs, and drawers.
class AppBackButton extends StatelessWidget {
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool showBorder;

  const AppBackButton({
    super.key,
    required this.onTap,
    this.size = 36,
    this.iconSize = 20,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'رجوع',
      child: Material(
        color: showBorder ? const Color(0xFF0E1218) : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: showBorder
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.borderSubtle,
                      width: 1.1,
                    ),
                  )
                : null,
            alignment: Alignment.center,
            child: Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}

/// Detects horizontal edge-swipe back gestures (from either screen edge,
/// matching iOS/iPhone muscle memory in both RTL and LTR) without blocking
/// inner horizontal or vertical scroll views.
class EdgeSwipeBack extends StatefulWidget {
  final Widget child;
  final VoidCallback onBack;
  final double edgeWidth;

  const EdgeSwipeBack({
    super.key,
    required this.child,
    required this.onBack,
    this.edgeWidth = 34,
  });

  @override
  State<EdgeSwipeBack> createState() => _EdgeSwipeBackState();
}

class _EdgeSwipeBackState extends State<EdgeSwipeBack> {
  double? _startX;
  double? _startY;
  bool _trackingFromLeft = false;
  bool _trackingFromRight = false;
  bool _triggered = false;

  void _reset() {
    _startX = null;
    _startY = null;
    _trackingFromLeft = false;
    _trackingFromRight = false;
    _triggered = false;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _reset();
        final width = MediaQuery.sizeOf(context).width;
        final x = event.position.dx;
        if (x <= widget.edgeWidth) {
          _startX = x;
          _startY = event.position.dy;
          _trackingFromLeft = true;
        } else if (x >= width - widget.edgeWidth) {
          _startX = x;
          _startY = event.position.dy;
          _trackingFromRight = true;
        }
      },
      onPointerMove: (event) {
        if (_triggered || _startX == null || _startY == null) return;
        final dx = event.position.dx - _startX!;
        final dy = (event.position.dy - _startY!).abs();

        // Cancel if user is scrolling vertically
        if (dy > 28 && dy > dx.abs()) {
          _reset();
          return;
        }

        final validLeftSwipe = _trackingFromLeft && dx > 60;
        final validRightSwipe = _trackingFromRight && dx < -60;
        if ((validLeftSwipe || validRightSwipe) && dx.abs() > dy * 1.4) {
          _triggered = true;
          widget.onBack();
        }
      },
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: widget.child,
    );
  }
}
