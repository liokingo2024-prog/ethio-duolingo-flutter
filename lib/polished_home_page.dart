import 'package:flutter/material.dart';

import 'category_data.dart';
import 'category_lesson.dart';
import 'lesson_page.dart';
import 'lesson_data.dart';

const _polishedGreen = Color(0xFF16834B);
const _polishedDarkGreen = Color(0xFF0E5B39);
const _polishedGold = Color(0xFFF3B43F);
const _polishedBackground = Color(0xFFF6F8F4);
const _polishedInk = Color(0xFF17211B);

class PolishedHomePage extends StatefulWidget {
  const PolishedHomePage({super.key});

  @override
  State<PolishedHomePage> createState() => _PolishedHomePageState();
}

class _PolishedHomePageState extends State<PolishedHomePage> {
  int _selectedTab = 0;
  bool _lessonCompleted = false;
  final Set<LearningCategory> _completedCategories = <LearningCategory>{};

  Future<void> _startLesson() async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const LessonPage(questions: greetingLesson),
      ),
    );

    if (completed == true && mounted) {
      setState(() => _lessonCompleted = true);
    }
  }

  Future<void> _openCategory(LearningCategory category) async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            CategoryLessonPage(definition: categoryDefinitionFor(category)),
      ),
    );

    if (completed == true && mounted) {
      setState(() => _completedCategories.add(category));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _polishedBackground,
      appBar: AppBar(
        backgroundColor: _polishedBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _polishedGreen,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.language_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Ethio Amharic',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          _TopBarStat(
            icon: Icons.local_fire_department_rounded,
            value: '3',
            color: Colors.deepOrange,
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFD9EFE1),
              foregroundColor: _polishedDarkGreen,
              child: const Text(
                'A',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _HomeTab(
              lessonCompleted: _lessonCompleted,
              completedCategories: _completedCategories,
              onStartLesson: _startLesson,
              onOpenCategory: _openCategory,
              onPractice: () => setState(() => _selectedTab = 1),
            ),
            _PracticeTab(
              completedCategories: _completedCategories,
              onOpenCategory: _openCategory,
            ),
            const _ProfileTab(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFD9EFE1),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _TopBarStat extends StatelessWidget {
  const _TopBarStat({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({
    required this.lessonCompleted,
    required this.completedCategories,
    required this.onStartLesson,
    required this.onOpenCategory,
    required this.onPractice,
  });

  final bool lessonCompleted;
  final Set<LearningCategory> completedCategories;
  final VoidCallback onStartLesson;
  final ValueChanged<LearningCategory> onOpenCategory;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('home-scroll-view'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        const Text(
          'Good morning, learner',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Selam! ሰላም',
          key: const Key('home-title'),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: _polishedInk,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 18),
        _JourneyHero(completed: lessonCompleted, onPressed: onStartLesson),
        const SizedBox(height: 14),
        _StatsRow(lessonCompleted: lessonCompleted),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your path',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            TextButton(onPressed: onPractice, child: const Text('View skills')),
          ],
        ),
        const SizedBox(height: 4),
        _PathLessonCard(completed: lessonCompleted, onPressed: onStartLesson),
        const SizedBox(height: 26),
        Text(
          'Practice skills',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        const Text(
          'Build all four skills for stronger Amharic.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 12),
        _SkillGrid(
          completedCategories: completedCategories,
          onOpenCategory: onOpenCategory,
        ),
      ],
    );
  }
}

class _JourneyHero extends StatelessWidget {
  const _JourneyHero({required this.completed, required this.onPressed});

  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_polishedDarkGreen, _polishedGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _polishedGreen.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AMHARIC JOURNEY',
                      style: TextStyle(
                        color: Color(0xFFB9E6C9),
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Foundations',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Greetings & everyday essentials',
                      style: TextStyle(color: Color(0xFFD6F1DE)),
                    ),
                  ],
                ),
              ),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 5,
                  ),
                ),
                child: const Icon(
                  Icons.waving_hand_rounded,
                  color: _polishedGold,
                  size: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: completed ? 1 : 0.2,
                    minHeight: 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    color: _polishedGold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                completed ? 'Complete' : '1 of 5',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('start-lesson-button'),
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _polishedDarkGreen,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: Icon(completed ? Icons.refresh_rounded : Icons.play_arrow),
              label: Text(
                completed ? 'Practice again' : 'Continue learning',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.lessonCompleted});

  final bool lessonCompleted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MiniStat(
            icon: Icons.local_fire_department_rounded,
            label: 'Streak',
            value: '3 days',
            color: Colors.deepOrange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MiniStat(
            icon: Icons.bolt_rounded,
            label: 'Today',
            value: lessonCompleted ? '10 XP' : '0 XP',
            color: _polishedGold,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: _MiniStat(
            icon: Icons.emoji_events_outlined,
            label: 'Level',
            value: 'Beginner',
            color: _polishedGreen,
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _PathLessonCard extends StatelessWidget {
  const _PathLessonCard({required this.completed, required this.onPressed});

  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFD9EFE1),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              completed ? Icons.check_rounded : Icons.waving_hand_rounded,
              color: _polishedGreen,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unit 1 · Foundations',
                  style: TextStyle(
                    color: _polishedGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Greetings & essentials',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('path-lesson-button'),
            onPressed: onPressed,
            tooltip: 'Open lesson',
            style: IconButton.styleFrom(
              backgroundColor: _polishedGreen,
              foregroundColor: Colors.white,
            ),
            icon: Icon(completed ? Icons.refresh : Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
  }
}

class _SkillGrid extends StatelessWidget {
  const _SkillGrid({
    required this.completedCategories,
    required this.onOpenCategory,
  });

  final Set<LearningCategory> completedCategories;
  final ValueChanged<LearningCategory> onOpenCategory;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.02,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: categoryDefinitions.map((definition) {
        return _SkillCard(
          definition: definition,
          completed: completedCategories.contains(definition.category),
          onPressed: () => onOpenCategory(definition.category),
        );
      }).toList(),
    );
  }
}

class _SkillCard extends StatelessWidget {
  const _SkillCard({
    required this.definition,
    required this.completed,
    required this.onPressed,
  });

  final CategoryDefinition definition;
  final bool completed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(definition.category);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        key: Key('category-card-${definition.category.name}'),
        borderRadius: BorderRadius.circular(22),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      _categoryIcon(definition.category),
                      color: color,
                    ),
                  ),
                  if (completed)
                    Icon(Icons.check_circle_rounded, color: color, size: 21),
                ],
              ),
              const Spacer(),
              Text(
                definition.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                completed
                    ? 'Completed · Practice again'
                    : definition.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PracticeTab extends StatelessWidget {
  const _PracticeTab({
    required this.completedCategories,
    required this.onOpenCategory,
  });

  final Set<LearningCategory> completedCategories;
  final ValueChanged<LearningCategory> onOpenCategory;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Practice hub',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose a skill and keep your Amharic moving forward.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          _SkillGrid(
            completedCategories: completedCategories,
            onOpenCategory: onOpenCategory,
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _polishedDarkGreen,
              borderRadius: BorderRadius.circular(26),
            ),
            child: const Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Color(0xFFD9EFE1),
                  foregroundColor: _polishedDarkGreen,
                  child: Text(
                    'A',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Amharic learner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'English interface · Amharic path',
                  style: TextStyle(color: Color(0xFFD6F1DE)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _ProfileRow(
            icon: Icons.local_fire_department_rounded,
            title: 'Current streak',
            value: '3 days',
          ),
          const _ProfileRow(
            icon: Icons.bolt_rounded,
            title: 'Total XP',
            value: '30 XP',
          ),
          const _ProfileRow(
            icon: Icons.translate_rounded,
            title: 'Learning',
            value: 'Amharic',
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFD9EFE1),
        foregroundColor: _polishedGreen,
        child: Icon(icon),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    );
  }
}

IconData _categoryIcon(LearningCategory category) {
  switch (category) {
    case LearningCategory.spelling:
      return Icons.spellcheck_rounded;
    case LearningCategory.wordBuilding:
      return Icons.view_module_rounded;
    case LearningCategory.pronunciation:
      return Icons.record_voice_over_rounded;
    case LearningCategory.writing:
      return Icons.edit_rounded;
  }
}

Color _categoryColor(LearningCategory category) {
  switch (category) {
    case LearningCategory.spelling:
      return const Color(0xFF3C70D6);
    case LearningCategory.wordBuilding:
      return const Color(0xFF9B57C7);
    case LearningCategory.pronunciation:
      return const Color(0xFFE17A32);
    case LearningCategory.writing:
      return const Color(0xFF16834B);
  }
}
