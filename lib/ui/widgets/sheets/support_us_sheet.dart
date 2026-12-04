import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:looper_player/core/services/haptics/app_haptics.dart';
import 'package:looper_player/core/services/support_prompt.dart';
import 'package:looper_player/core/theme/app_fonts.dart';
import 'package:looper_player/core/utils/app_links.dart';
import 'package:looper_player/core/utils/motion.dart';
import 'package:looper_player/features/settings/presentation/screens/settings_view/settings_view.dart';
import 'package:looper_player/l10n/app_localizations.dart';
import 'package:looper_player/ui/widgets/sheets/sheet_drag_handle.dart';

/// Opens the "Support Looper's development!" sheet (Figma Frame 68020) and
/// records the showing for [SupportPrompt]'s schedule.
Future<void> showSupportUsSheet(BuildContext context, WidgetRef ref) async {
  final visible = ref.read(supportUsSheetVisibleProvider.notifier);
  visible.set(true);
  await SupportPrompt.markShown();
  if (!context.mounted) {
    visible.set(false);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    barrierColor: Colors.black54,
    builder: (_) => const _SupportUsSheet(),
  );
  visible.set(false);
}

class _SupportUsSheet extends StatelessWidget {
  const _SupportUsSheet();

  static const _bandHeight = 134.0;

  Future<void> _open(BuildContext context, String url, int waitDays) async {
    AppHaptics.medium();
    await SupportPrompt.extendTo(waitDays);
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (context.mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      child: ColoredBox(
        color: const Color(0xFF0D0D0D),
        child: SingleChildScrollView(
          child: Stack(
            children: [
              _MarqueeBand(
                text: l10n.supportSheetBackdrop,
                height: _bandHeight,
              ),
              const Positioned(
                top: 15,
                left: 0,
                right: 0,
                child: Center(child: SheetDragHandle()),
              ),
              const Positioned(top: 98, left: -62, child: _BlinkingMascot()),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  19,
                  156,
                  19,
                  MediaQuery.paddingOf(context).bottom + 29,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 90, right: 6),
                      child: Text(
                        l10n.supportSheetTitle,
                        textAlign: TextAlign.right,
                        style: AppFonts.settingsStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          height: 1.12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 34),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        l10n.supportDevelopmentDesc,
                        style: AppFonts.settingsStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.43,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    _SheetButton(
                      height: 68,
                      icon: SvgPicture.asset(
                        'assets/icons/app/coffee.svg',
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      label: l10n.supportOnKofi,
                      onTap: () =>
                          _open(context, AppLinks.koFi, SupportPrompt.kofiDays),
                    ),
                    const SizedBox(height: 10),
                    _SheetButton(
                      icon: const Icon(
                        Icons.star_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                      label: l10n.supportSheetStarGithub,
                      onTap: () => _open(
                        context,
                        AppLinks.githubRepo,
                        SupportPrompt.starDays,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SheetButton(
                      label: l10n.supportSheetNoThanks,
                      dim: true,
                      onTap: () {
                        AppHaptics.light();
                        Navigator.of(context).maybePop();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 65,
    this.dim = false,
  });

  final String label;
  final VoidCallback onTap;
  final Widget? icon;
  final double height;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF181819),
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 10)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.settingsStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: dim
                        ? Colors.white.withValues(alpha: 0.5)
                        : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The grey band's two rows of backdrop words, scrolling sideways in
/// opposite directions (held still under reduced motion).
class _MarqueeBand extends StatefulWidget {
  const _MarqueeBand({required this.text, required this.height});

  final String text;
  final double height;

  @override
  State<_MarqueeBand> createState() => _MarqueeBandState();
}

class _MarqueeBandState extends State<_MarqueeBand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scroll = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  static final _style = AppFonts.settingsStyle(
    fontSize: 64,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: const Color(0xFF2E2E2E),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reducedOf(context)) {
      _scroll.stop();
    } else if (!_scroll.isAnimating) {
      _scroll.repeat();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phrase = '${widget.text}   ';
    final painter = TextPainter(
      text: TextSpan(text: phrase, style: _style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    // Enough copies to cover the band while one copy's width scrolls by.
    final copies = (MediaQuery.sizeOf(context).width / w).ceil() + 3;
    Widget row(double dx, double dy) => Transform.translate(
      offset: Offset(dx, dy),
      child: Text(phrase * copies, softWrap: false, style: _style),
    );

    return Container(
      height: widget.height,
      color: const Color(0xFF232323),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            maxWidth: double.infinity,
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (context, _) {
                final shift = _scroll.value * w;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    row(-shift - 113 % w, -10), // leftwards
                    row(shift - 2 * w + 31 % w, -2), // rightwards
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The mascot from the frame, blinking like a person every 1.5 s: the eyes
/// squeeze shut fast and open a little slower.
class _BlinkingMascot extends StatefulWidget {
  const _BlinkingMascot();

  @override
  State<_BlinkingMascot> createState() => _BlinkingMascotState();
}

class _BlinkingMascotState extends State<_BlinkingMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  // Open most of the period; ~70 ms to close, ~110 ms to open again.
  static final _eyeScale = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 1320),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.08,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 70,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.08,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 110,
    ),
  ]);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reducedOf(context)) {
      _blink.stop();
      _blink.value = 0;
    } else if (!_blink.isAnimating) {
      _blink.repeat();
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 164,
      height: 143,
      child: Stack(
        children: [
          SvgPicture.asset('assets/icons/app/support_mascot_body.svg'),
          AnimatedBuilder(
            animation: _blink,
            builder: (context, child) => Transform(
              // The eyes' shared centre (x 65, y 127.5 in the frame).
              alignment: const Alignment(0.549, -0.587),
              transform: Matrix4.diagonal3Values(
                1,
                _eyeScale.transform(_blink.value),
                1,
              ),
              child: child,
            ),
            child: SvgPicture.asset('assets/icons/app/support_mascot_eyes.svg'),
          ),
        ],
      ),
    );
  }
}
