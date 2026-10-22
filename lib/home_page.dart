import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'curriculum.dart';
import 'lesson_page.dart';
import 'sound_effects.dart';
import 'sound_toggle.dart';
import 'speech_service.dart';

const _green = Color(0xFF16834B);
const _darkGreen = Color(0xFF0E5B39);
const _gold = Color(0xFFF3B43F);
const _background = Color(0xFFF6F8F4);
const _ink = Color(0xFF17211B);
const _stoneDark = Color(0xFFD3DAD2);

const double _stepHeight = 88;
const double _stepWidth = 78;
const int _flight = 6;
const double _treadTop = 22;
const double _treadFront = 30;

/// Local progress keys. The path position and the XP total survive a restart,
/// on the web (localStorage) and on Android (SharedPreferences).
const String _completedKey = 'completed_levels';
const String _xpKey = 'total_xp';

/// The single learning path, drawn as a staircase. There is no lesson picker:
/// the app decides the next level, and a stick figure climbs one step each time
/// a level is cleared.
class HomePage extends StatefulWidget {
  const HomePage({super.key, this.speech});

  /// Injected in tests; the platform implementation is used when null.
  final SpeechService? speech;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late final SpeechService _speech;
  late final bool _ownsSpeech;
  late final AnimationController _idle;
  late final AnimationController _climb;
  late final ScrollController _scroll;

  int _completed = 0;
  int _xp = 0;
  int _fromStep = 0;
  int _toStep = 0;
  bool _landed = false;

  LevelSpec get _currentLevel => curriculum[_completed.clamp(0, 99)];

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _climb = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(_onClimbTick);
    _scroll = ScrollController();
    _ownsSpeech = widget.speech == null;
    _speech = widget.speech ?? DeviceSpeechService();
    _restoreProgress();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrent());
  }

  /// Loads the saved path position. A missing or unreadable store simply leaves
  /// the learner at level 1.
  Future<void> _restoreProgress() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int saved = (prefs.getInt(_completedKey) ?? 0).clamp(
        0,
        curriculum.length,
      );
      final int savedXp = prefs.getInt(_xpKey) ?? 0;
      if (!mounted) return;
      if (saved == 0 && savedXp == 0) return;
      setState(() {
        _completed = saved;
        _xp = savedXp;
        _fromStep = math.min(saved, curriculum.length - 1);
        _toStep = _fromStep;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrent());
    } catch (_) {
      // Storage is unavailable: progress still works for this session.
    }
  }

  Future<void> _saveProgress() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_completedKey, _completed);
      await prefs.setInt(_xpKey, _xp);
    } catch (_) {
      // Storage is unavailable: progress still works for this session.
    }
  }

  @override
  void dispose() {
    if (_ownsSpeech) _speech.dispose();
    _idle.dispose();
    _climb
      ..removeListener(_onClimbTick)
      ..dispose();
    _scroll.dispose();
    super.dispose();
  }

  double _stepTop(int index, double contentHeight) =>
      contentHeight - 140 - (index + 1) * _stepHeight;

  double _laneX(int index, double width) {
    final lane = index % _flight;
    final flightIndex = index ~/ _flight;
    final span = width - _stepWidth;
    final ratio = lane / (_flight - 1);
    return flightIndex.isOdd ? span * (1 - ratio) : span * ratio;
  }

  void _jumpToCurrent({bool animate = false}) {
    if (!_scroll.hasClients) return;
    final viewport = _scroll.position.viewportDimension;
    final contentHeight = _contentHeight;
    final target = _stepTop(_completed, contentHeight) - viewport * 0.55;
    final offset = target.clamp(0.0, _scroll.position.maxScrollExtent);
    if (animate) {
      _scroll.animateTo(
        offset,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _scroll.jumpTo(offset);
    }
  }

  double get _contentHeight => curriculum.length * _stepHeight + 220;

  /// A soft footstep as the climber lands on the next stair.
  void _onClimbTick() {
    if (_climb.value >= 0.86) {
      if (!_landed) {
        _landed = true;
        soundEffects.play(GameSound.step);
      }
    } else if (_climb.value < 0.2) {
      _landed = false;
    }
  }

  Future<void> _openLevel(LevelSpec level) async {
    soundEffects.play(GameSound.tap);
    final passed = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, animation, secondary) =>
            LevelLessonPage(level: level, speech: _speech),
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

    final advanced = level.number == _completed + 1;
    setState(() {
      _xp += level.xp;
      if (advanced) {
        _fromStep = _completed;
        _completed++;
        _toStep = math.min(_completed, curriculum.length - 1);
      }
    });

    _saveProgress();

    if (advanced) {
      _climb.forward(from: 0);
      _jumpToCurrent(animate: true);
    }

    if (!mounted) return;
    final TrackSpec finished = level.trackSpec;
    final int? nextLevel = nextTrackLevel(finished.track);
    final bool finishedTrack =
        advanced && level.number == finished.lastLevel && nextLevel != null;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _darkGreen,
          content: Text(
            finishedTrack
                ? '${finished.title} complete! '
                      '${trackOfLevel(nextLevel).title} unlocked.'
                : 'Level ${level.number} complete · +${level.xp} XP',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
  }

  void _tapNode(LevelSpec level) {
    if (level.number > _completed + 1) {
      soundEffects.play(GameSound.tap);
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
            Expanded(child: _buildStairs(context)),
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
              const SizedBox(width: 2),
              const SoundToggle(key: Key('home-sound-toggle'), color: _ink),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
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
                  '${level.trackSpec.title} · lesson ${level.trackLevel} '
                  'of ${level.trackSpec.levelCount}',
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
          _TrackStrip(completed: _completed),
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
                    : 'Continue · ${level.trackSpec.title} '
                          '${level.trackLevel}',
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

  Widget _buildStairs(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth - 40, 240.0);
        final contentHeight = _contentHeight;

        return SingleChildScrollView(
          key: const Key('home-path'),
          controller: _scroll,
          child: SizedBox(
            height: contentHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _StringerPainter(
                      centers: <Offset>[
                        for (var index = 0; index < curriculum.length; index++)
                          Offset(
                            20 + _laneX(index, width) + _stepWidth / 2,
                            _stepTop(index, contentHeight) + 30,
                          ),
                      ],
                      cleared: _completed,
                    ),
                  ),
                ),
                for (var index = 0; index < curriculum.length; index++)
                  _buildStep(index, width, contentHeight),
                _buildClimber(width, contentHeight),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStep(int index, double width, double contentHeight) {
    final level = curriculum[index];
    final state = level.number <= _completed
        ? _NodeState.done
        : level.number == _completed + 1
        ? _NodeState.current
        : _NodeState.locked;

    return Positioned(
      left: 20 + _laneX(index, width),
      top: _stepTop(index, contentHeight),
      child: _StairStep(
        level: level,
        state: state,
        idle: _idle,
        onPressed: () => _tapNode(level),
      ),
    );
  }

  Widget _buildClimber(double width, double contentHeight) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_climb, _idle]),
      builder: (context, child) {
        final raw = _climb.value;
        // Pause for a crouch, then travel, so the climb has weight.
        final travel = Curves.easeInOutCubic.transform(
          ((raw - 0.08) / 0.84).clamp(0.0, 1.0),
        );
        final crouch = raw < 0.08
            ? raw / 0.08
            : raw > 0.92
            ? (1 - raw) / 0.08
            : 0.0;

        final fromX = _laneX(_fromStep, width) + _stepWidth / 2;
        final toX = _laneX(_toStep, width) + _stepWidth / 2;
        final fromY = _stepTop(_fromStep, contentHeight);
        final toY = _stepTop(_toStep, contentHeight);

        final climbing = _climb.isAnimating;
        final pose = _idlePose(_idle.value);
        final x = 20 + fromX + (toX - fromX) * travel;
        // A small arc makes the climb read as stepping up, not sliding.
        final arc = climbing ? -math.sin(math.pi * travel) * 16 : 0.0;
        final y = fromY + (toY - fromY) * travel + arc;

        return Positioned(
          left: x - 24,
          top: y - 56,
          child: Transform.scale(
            scale: 1 - crouch * 0.05,
            alignment: Alignment.bottomCenter,
            child: IgnorePointer(
              child: SizedBox(
                width: 48,
                height: 80,
                child: KeyedSubtree(
                  key: ValueKey<String>(
                    'climber-action-${climbing ? 'climb' : pose.action.name}',
                  ),
                  child: RepaintBoundary(
                    key: const Key('climber-shot'),
                    child: CustomPaint(
                      key: const Key('home-climber'),
                      painter: _StickFigurePainter(
                        phase: climbing
                            ? travel *
                                  math.max(_toStep - _fromStep, 1) *
                                  math.pi *
                                  4
                            : _idle.value * math.pi * 2 * 12,
                        stride: climbing ? 1 : 0,
                        hop: climbing ? 0 : pose.hop,
                        squat: climbing ? 0 : pose.squat,
                        armLift: climbing ? 0 : pose.armLift,
                        armOut: climbing ? 0 : pose.armOut,
                        wave: climbing ? 0 : pose.wave,
                        legSpread: climbing ? 0 : pose.legSpread,
                        lean: climbing ? 0 : pose.lean,
                        squash: climbLanding(raw),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// What the climber does while waiting: a loop of exercises, all on the spot.
  _IdlePose _idlePose(double t) {
    const waveEnd = 0.14;
    const jackEnd = 0.38;
    const squatEnd = 0.56;
    const starEnd = 0.74;
    const stretchEnd = 0.90;

    if (t < waveEnd) {
      final lift = math.sin(t / waveEnd * math.pi);
      return _IdlePose(action: _Action.wave, armLift: lift, wave: lift);
    }
    if (t < jackEnd) {
      final open = _reps((t - waveEnd) / (jackEnd - waveEnd), 3);
      return _IdlePose(
        action: _Action.jacks,
        armLift: open,
        legSpread: open,
        hop: open * 6,
      );
    }
    if (t < squatEnd) {
      final down = _reps((t - jackEnd) / (squatEnd - jackEnd), 2);
      return _IdlePose(action: _Action.squat, squat: down, armOut: down * 0.85);
    }
    if (t < starEnd) {
      final open = _reps((t - squatEnd) / (starEnd - squatEnd), 2);
      return _IdlePose(
        action: _Action.star,
        armOut: open,
        legSpread: open,
        hop: open * 6,
      );
    }
    if (t < stretchEnd) {
      final p = (t - starEnd) / (stretchEnd - starEnd);
      final lift = math.sin(p * math.pi);
      return _IdlePose(
        action: _Action.stretch,
        armLift: lift,
        lean: math.sin(p * math.pi * 2) * 0.8 * lift,
      );
    }
    return const _IdlePose(action: _Action.rest);
  }

  /// 0 → 1 → 0, [count] times across a normalised phase.
  double _reps(double p, int count) =>
      0.5 - 0.5 * math.cos((p * count % 1.0) * math.pi * 2);

  /// A short squash when the climber lands on the next step.
  double climbLanding(double raw) {
    if (!_climb.isAnimating || raw < 0.88) return 0;
    return math.sin((raw - 0.88) / 0.12 * math.pi) * 2.4;
  }
}

enum _NodeState { done, current, locked }

class _StairStep extends StatelessWidget {
  const _StairStep({
    required this.level,
    required this.state,
    required this.idle,
    required this.onPressed,
  });

  final LevelSpec level;
  final _NodeState state;
  final Animation<double> idle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDone = state == _NodeState.done;
    final isCurrent = state == _NodeState.current;

    // A step is drawn as a lit top surface over a shaded front face, so the
    // character standing on it has something to stand on.
    final topFace = isCurrent
        ? const LinearGradient(
            colors: <Color>[Color(0xFF43C588), Color(0xFF1E9A58)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : isDone
        ? const LinearGradient(
            colors: <Color>[Color(0xFFFFFBEF), Color(0xFFF7E1AE)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: <Color>[Color(0xFFF9FBF7), Color(0xFFE9EDE7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    final frontFace = isCurrent
        ? const LinearGradient(
            colors: <Color>[Color(0xFF128A50), _darkGreen],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : isDone
        ? const LinearGradient(
            colors: <Color>[Color(0xFFEFD7A0), Color(0xFFE2C489)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : const LinearGradient(
            colors: <Color>[Color(0xFFDDE3DA), Color(0xFFCFD6CC)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          );

    final riser = isCurrent
        ? const Color(0xFF0B4F31)
        : isDone
        ? const Color(0xFFD3AE6E)
        : _stoneDark;

    final label = isCurrent
        ? Colors.white
        : isDone
        ? _darkGreen
        : Colors.black45;

    return Material(
      key: ValueKey<String>('path-node-${level.number}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: _stepWidth,
          height: _stepHeight,
          child: Column(
            // The tread must start exactly at the step's top edge: the climber
            // is positioned from that same line, so end-alignment would leave
            // him hovering above the platform.
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              AnimatedBuilder(
                animation: idle,
                builder: (context, child) => Transform.scale(
                  scale:
                      1 +
                      0.025 * (0.5 - 0.5 * math.cos(idle.value * math.pi * 2)),
                  child: child,
                ),
                child: Container(
                  key: ValueKey<String>('path-tread-${level.number}'),
                  width: _stepWidth,
                  height: _treadTop + _treadFront,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: isCurrent
                            ? _green.withValues(alpha: 0.45)
                            : Colors.black.withValues(alpha: 0.10),
                        blurRadius: isCurrent ? 18 : 8,
                        offset: const Offset(0, 6),
                      ),
                    ],
                    border: Border.all(
                      color: isCurrent
                          ? Colors.white.withValues(alpha: 0.55)
                          : Colors.white,
                      width: isCurrent ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      Container(
                        height: _treadTop,
                        decoration: BoxDecoration(gradient: topFace),
                      ),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(gradient: frontFace),
                          child: Center(
                            child: isDone
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: _darkGreen,
                                    size: 24,
                                  )
                                : isCurrent
                                ? const SizedBox.shrink()
                                : Text(
                                    '${level.number}',
                                    style: TextStyle(
                                      color: label,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The riser: gives the platform its stair thickness.
              Container(
                width: _stepWidth - 12,
                height: 12,
                decoration: BoxDecoration(
                  color: riser,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                ),
              ),
              if (isCurrent)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    'START',
                    style: TextStyle(
                      color: _green,
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w900,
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

/// Draws the staircase stringer: one thick, rounded run between consecutive
/// steps so the platforms read as a single flight of stairs.
class _StringerPainter extends CustomPainter {
  const _StringerPainter({required this.centers, required this.cleared});

  final List<Offset> centers;
  final int cleared;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < centers.length - 1; index++) {
      final done = index + 1 < cleared;
      final leading = index + 1 == cleared;
      final paint = Paint()
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..color = done
            ? const Color(0xFFF3E2BE)
            : leading
            ? _green.withValues(alpha: 0.30)
            : _stoneDark.withValues(alpha: 0.55);
      canvas.drawLine(centers[index], centers[index + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StringerPainter oldDelegate) =>
      oldDelegate.cleared != cleared || oldDelegate.centers != centers;
}

/// A tiny hand-drawn climber: stick body, swinging limbs, soft shadow.
enum _Action { wave, jacks, squat, star, stretch, rest }

class _IdlePose {
  const _IdlePose({
    this.action = _Action.rest,
    this.hop = 0,
    this.squat = 0,
    this.armLift = 0,
    this.armOut = 0,
    this.wave = 0,
    this.legSpread = 0,
    this.lean = 0,
  });

  final _Action action;

  /// Vertical hop in logical pixels.
  final double hop;

  /// 0 standing, 1 deep squat.
  final double squat;

  /// 0 arms down, 1 arms overhead.
  final double armLift;

  /// 0 arms down, 1 arms held out sideways.
  final double armOut;

  /// 0 no waving, 1 a raised hand waving.
  final double wave;

  /// 0 feet together, 1 feet apart.
  final double legSpread;

  /// -1..1 sideways sway of the torso.
  final double lean;
}

class _StickFigurePainter extends CustomPainter {
  const _StickFigurePainter({
    required this.phase,
    required this.stride,
    required this.hop,
    required this.squat,
    required this.armLift,
    required this.armOut,
    required this.wave,
    required this.legSpread,
    required this.lean,
    required this.squash,
  });

  final double phase;
  final double stride;
  final double hop;
  final double squat;
  final double armLift;
  final double armOut;
  final double wave;
  final double legSpread;
  final double lean;
  final double squash;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = size.height - 6;
    final footY = ground - hop + squash;
    final centerX = size.width / 2;

    // The contact shadow stays on the tread, even mid-jump.
    final lift = (hop / 4).clamp(0.0, 1.0);
    final shadow = Paint()
      ..color = const Color(0xFF07301E).withValues(alpha: 0.30 - lift * 0.15)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, ground + 3),
        width: 28 - lift * 10,
        height: 7 - lift * 3,
      ),
      shadow,
    );

    final hip = Offset(centerX, footY - (28 - squat * 14));
    final shoulder = Offset(hip.dx + lean * 5, hip.dy - (23 - squat * 6));
    final head = shoulder.translate(lean * 2.5, -11);

    final spread = legSpread * 7;
    final legSwing = math.sin(phase) * stride * 8;
    final leftFoot = Offset(centerX - 7 - spread - legSwing, footY);
    final rightFoot = Offset(centerX + 7 + spread + legSwing, footY);

    // Knees bow outwards even when he stands, so the two legs never merge into
    // one line, and push further out as he squats.
    final kneeOut = 4.2 + squat * 9;
    final leftKnee = Offset(
      (hip.dx + leftFoot.dx) / 2 - kneeOut,
      (hip.dy + leftFoot.dy) / 2 + squat * 2.5,
    );
    final rightKnee = Offset(
      (hip.dx + rightFoot.dx) / 2 + kneeOut,
      (hip.dy + rightFoot.dy) / 2 + squat * 2.5,
    );

    final armSwing = math.sin(phase) * stride * 7;
    Offset hand(double side) {
      final rest = shoulder.translate(side * (9 + armSwing), 14);
      final out = shoulder.translate(side * 19, 1);
      final up = shoulder.translate(side * 20, -16);
      final swung = Offset.lerp(rest, out, armOut.clamp(0.0, 1.0))!;
      // Only the waving arm goes up, so the other keeps the silhouette open.
      final lift = (side > 0 ? armLift : armLift * 0.2).clamp(0.0, 1.0);
      final raised = Offset.lerp(swung, up, lift)!;
      if (side > 0 && wave > 0) {
        return raised.translate(math.sin(phase * 3) * 6 * wave, 0);
      }
      return raised;
    }

    final leftHand = hand(-1);
    final rightHand = hand(1);

    final body = Paint()
      ..color = _darkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Both legs stay fully opaque: a faded leg disappears against the green
    // tread. Depth comes from the stray thickness and the knee joints.
    final backLeg = Paint()
      ..color = const Color(0xFF1A6C45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final joint = Paint()..color = const Color(0xFF9FF0C4);

    canvas.drawLine(hip, shoulder, body);
    canvas.drawLine(hip, leftKnee, backLeg);
    canvas.drawLine(leftKnee, leftFoot, backLeg);
    canvas.drawLine(hip, rightKnee, body);
    canvas.drawLine(rightKnee, rightFoot, body);
    canvas.drawLine(shoulder, leftHand, body);
    canvas.drawLine(shoulder, rightHand, body);
    canvas.drawCircle(head, 8.5, Paint()..color = _darkGreen);
    // Knee joints, so the bend is visible even in the standing pose.
    canvas.drawCircle(leftKnee, 2.7, joint);
    canvas.drawCircle(rightKnee, 2.7, joint);
    // Feet, so each leg ends in something readable on the tread.
    canvas.drawLine(leftFoot, leftFoot.translate(-4, 0), backLeg);
    canvas.drawLine(rightFoot, rightFoot.translate(4, 0), body);
  }

  @override
  bool shouldRepaint(covariant _StickFigurePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.stride != stride ||
      oldDelegate.hop != hop ||
      oldDelegate.squat != squat ||
      oldDelegate.armLift != armLift ||
      oldDelegate.armOut != armOut ||
      oldDelegate.wave != wave ||
      oldDelegate.legSpread != legSpread ||
      oldDelegate.lean != lean ||
      oldDelegate.squash != squash;
}

/// The five tracks, with the active one highlighted and finished ones ticked.
class _TrackStrip extends StatelessWidget {
  const _TrackStrip({required this.completed});

  final int completed;

  @override
  Widget build(BuildContext context) {
    final TrackSpec current = trackOfLevel(
      completed.clamp(0, curriculum.length - 1) + 1,
    );
    return SizedBox(
      height: 74,
      child: Row(
        children: <Widget>[
          for (var index = 0; index < tracks.length; index++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == tracks.length - 1 ? 0 : 6,
                ),
                child: _TrackChip(
                  key: Key('track-${tracks[index].track.name}'),
                  spec: tracks[index],
                  active: tracks[index].track == current.track,
                  done: completed >= tracks[index].lastLevel,
                  cleared: (completed - tracks[index].firstLevel + 1).clamp(
                    0,
                    tracks[index].levelCount,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackChip extends StatelessWidget {
  const _TrackChip({
    super.key,
    required this.spec,
    required this.active,
    required this.done,
    required this.cleared,
  });

  final TrackSpec spec;
  final bool active;
  final bool done;
  final int cleared;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE7F2EA) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? _green : Colors.black.withValues(alpha: 0.07),
          width: active ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 14,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                spec.title,
                maxLines: 1,
                style: TextStyle(
                  color: active
                      ? _darkGreen
                      : done
                      ? _green
                      : Colors.black54,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const Spacer(),
          Text(
            done ? 'Done' : '$cleared/${spec.levelCount}',
            maxLines: 1,
            style: TextStyle(
              color: done ? _green : Colors.black45,
              fontWeight: FontWeight.w700,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: done ? 1 : cleared / spec.levelCount,
              minHeight: 4,
              backgroundColor: _green.withValues(alpha: 0.10),
              color: _green,
            ),
          ),
        ],
      ),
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
