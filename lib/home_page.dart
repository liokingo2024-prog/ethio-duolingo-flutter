import 'package:flutter/material.dart';

import 'curriculum.dart';
import 'lesson_page.dart';

const _green = Color(0xFF16834B);
const _darkGreen = Color(0xFF0E5B39);
const _gold = Color(0xFFF3B43F);
const _background = Color(0xFFF6F8F4);
const _ink = Color(0xFF17211B);

/// The single learning path. There is no lesson picker: the app decides the
/// next level, exactly like a Duolingo path.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final ScrollController _scroll;
  int _completed = 0;
  int _xp = 0;

  LevelSpec get _currentLevel => curriculum[_completed.clamp(0, 99)];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      lowerBound: 0.96,
      upperBound: 1.04,
    )..repeat(reverse: true);
    _scroll = ScrollController(initialScrollOffset: _offsetForCurrent());
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Keeps the active node just above the header instead of off-screen.
  double _offsetForCurrent() {
    final offset = _completed * 104.0 - 180;
    return offset < 0 ? 0 : offset;
  }

  Future<void> _openLevel(LevelSpec level) async {
    final passed = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, animation, secondary) => LevelLessonPage(level: level),
        transitionsBuilder: (_, animation, secondary, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );

    if (passed != true || !mounted) return;

    setState(() {
      _xp += level.xp;
      if (level.number == _completed + 1) _completed++;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _offsetForCurrent(),
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
      );
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkGreen,
          content: Text(
            'Level ${level.number} complete · +${level.xp} XP',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
  }

  void _tapNode(LevelSpec level) {
    if (level.number > _completed + 1) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Pass level ${_completed + 1} first.'),
          ),
        );
      return;
    }
    _openLevel(level);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildHeader(context),
            Expanded(child: _buildPath(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final level = _currentLevel;
    final progress = _completed / curriculum.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Ethio Amharic',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              _HeaderPill(
                key: const Key('home-streak'),
                icon: Icons.local_fire_department_rounded,
                value: '$_completed',
                color: _gold,
              ),
              const SizedBox(width: 8),
              _HeaderPill(
                key: const Key('home-xp'),
                icon: Icons.bolt_rounded,
                value: '$_xp',
                color: _green,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[_darkGreen, _green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: _green.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Level ${level.number} of ${curriculum.length}',
                        key: const Key('home-level-label'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        level.difficulty.toUpperCase(),
                        key: const Key('home-difficulty'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Unit ${level.unit} · ${level.unitTitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFD6F1DE)),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) => LinearProgressIndicator(
                      key: const Key('home-progress-bar'),
                      value: value,
                      minHeight: 10,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      color: _gold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_completed ${_completed == 1 ? 'level' : 'levels'} cleared · '
                  '${curriculum.length - _completed} to go',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD6F1DE),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('continue-lesson-button'),
              onPressed: () => _openLevel(level),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                _completed >= curriculum.length
                    ? 'Review level 100'
                    : 'Continue · level ${level.number}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPath(BuildContext context) {
    return ListView.builder(
      key: const Key('home-path'),
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: curriculum.length,
      itemBuilder: (context, index) {
        // reverse: true puts level 1 at the bottom, like a climbing path.
        final level = curriculum[index];
        final state = level.number <= _completed
            ? _NodeState.done
            : level.number == _completed + 1
            ? _NodeState.current
            : _NodeState.locked;
        final lane = index % 4;
        final alignment = switch (lane) {
          0 => -0.62,
          1 => -0.18,
          2 => 0.34,
          _ => 0.66,
        };

        return SizedBox(
          height: 104,
          child: Align(
            alignment: Alignment(alignment, 0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _PathNode(
                  level: level,
                  state: state,
                  pulse: _pulse,
                  onPressed: () => _tapNode(level),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _NodeState { done, current, locked }

class _PathNode extends StatelessWidget {
  const _PathNode({
    required this.level,
    required this.state,
    required this.pulse,
    required this.onPressed,
  });

  final LevelSpec level;
  final _NodeState state;
  final Animation<double> pulse;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isCurrent = state == _NodeState.current;
    final isDone = state == _NodeState.done;

    final Color background = isCurrent
        ? _green
        : isDone
        ? const Color(0xFFFFF4DC)
        : const Color(0xFFE7EBE6);
    final Color foreground = isCurrent
        ? Colors.white
        : isDone
        ? _darkGreen
        : Colors.black26;

    final node = Material(
      key: ValueKey<String>('path-node-${level.number}'),
      color: background,
      shape: const CircleBorder(),
      elevation: isCurrent ? 8 : 0,
      shadowColor: _green.withValues(alpha: 0.5),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: isCurrent ? 84 : 72,
          height: isCurrent ? 84 : 72,
          child: Center(
            child: isDone
                ? const Icon(Icons.check_rounded, size: 32)
                : isCurrent
                ? const Icon(Icons.play_arrow_rounded, size: 38)
                : Icon(Icons.lock_outline_rounded, size: 24, color: foreground),
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (isCurrent) ScaleTransition(scale: pulse, child: node) else node,
        const SizedBox(height: 4),
        Text(
          isCurrent ? 'START' : '${level.number}',
          style: TextStyle(
            color: isCurrent ? _green : Colors.black38,
            fontSize: isCurrent ? 11 : 12,
            letterSpacing: isCurrent ? 1.1 : 0,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}
