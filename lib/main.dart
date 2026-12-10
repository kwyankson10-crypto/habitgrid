import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const HabitGridApp());

const _bg = Color(0xFF0B1220);
const _card = Color(0xFF131C2E);
const _lime = Color(0xFF22C55E);

class HabitGridApp extends StatelessWidget {
  const HabitGridApp({super.key, this.skipSplash = false});
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HabitGrid',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
            seedColor: _lime, brightness: Brightness.dark, surface: _bg),
        scaffoldBackgroundColor: _bg,
      ),
      home: skipSplash ? const HomeScreen() : const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------- Splash

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, a, _) =>
            FadeTransition(opacity: a, child: const HomeScreen()),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: GridView.count(
                crossAxisCount: 4,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(16, (i) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 300 + i * 70),
                    curve: Curves.easeOut,
                    builder: (_, v, _) => Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: Color.lerp(
                            _card,
                            _lime.withValues(
                                alpha: [0.35, 0.6, 1.0, 0.8][(i * 7) % 4]),
                            v),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 26),
            const Text('HabitGrid',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Small squares. Big changes.',
                style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Model

const palette = [
  Color(0xFF22C55E),
  Color(0xFF38BDF8),
  Color(0xFFF472B6),
  Color(0xFFFBBF24),
  Color(0xFFA78BFA),
  Color(0xFFFB7185),
  Color(0xFF2DD4BF),
  Color(0xFFF97316),
];

const habitIcons = <IconData>[
  Icons.water_drop_rounded,
  Icons.fitness_center_rounded,
  Icons.menu_book_rounded,
  Icons.self_improvement_rounded,
  Icons.bedtime_rounded,
  Icons.directions_run_rounded,
  Icons.code_rounded,
  Icons.restaurant_rounded,
  Icons.music_note_rounded,
  Icons.brush_rounded,
  Icons.savings_rounded,
  Icons.no_drinks_rounded,
];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.colorIndex,
    required this.iconIndex,
    Set<String>? done,
  }) : done = done ?? {};

  final String id;
  String name;
  int colorIndex;
  int iconIndex;
  final Set<String> done;

  Color get color => palette[colorIndex % palette.length];
  IconData get icon => habitIcons[iconIndex % habitIcons.length];

  bool isDone(DateTime d) => done.contains(dayKey(d));
  void toggle(DateTime d) =>
      done.contains(dayKey(d)) ? done.remove(dayKey(d)) : done.add(dayKey(d));

  int get currentStreak {
    var d = today();
    if (!isDone(d)) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (isDone(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  int get bestStreak {
    if (done.isEmpty) return 0;
    final days = done.map(DateTime.parse).toList()..sort();
    var best = 1, run = 1;
    for (var i = 1; i < days.length; i++) {
      final diff = days[i].difference(days[i - 1]).inHours;
      // 23–25h tolerates DST changes.
      if (diff >= 23 && diff <= 25) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  double rateLast(int days) {
    final t = today();
    var c = 0;
    for (var i = 0; i < days; i++) {
      if (isDone(DateTime(t.year, t.month, t.day - i))) c++;
    }
    return c / days;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': colorIndex,
        'icon': iconIndex,
        'done': done.toList(),
      };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'] as String,
        name: j['name'] as String,
        colorIndex: j['color'] as int,
        iconIndex: j['icon'] as int,
        done: (j['done'] as List).cast<String>().toSet(),
      );
}

class Store {
  static const _k = 'habitgrid.habits.v1';
  static Future<List<Habit>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_k);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Habit.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> save(List<Habit> h) async =>
      (await SharedPreferences.getInstance())
          .setString(_k, jsonEncode(h.map((e) => e.toJson()).toList()));
}

// ---------------------------------------------------------------- Home

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Habit> _habits = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Store.load().then((h) {
      if (!mounted) return;
      setState(() {
        _habits = h;
        _loading = false;
      });
    });
  }

  void _save() => Store.save(_habits);

  void _toggle(Habit h, DateTime d) {
    HapticFeedback.lightImpact();
    setState(() => h.toggle(d));
    _save();
  }

  Future<void> _edit([Habit? h]) async {
    final result = await showModalBottomSheet<Habit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: _card,
      builder: (_) => HabitEditor(habit: h),
    );
    if (result == null) return;
    setState(() {
      final i = _habits.indexWhere((x) => x.id == result.id);
      i >= 0 ? _habits[i] = result : _habits.add(result);
    });
    _save();
  }

  Future<void> _openDetail(Habit h) async {
    final action = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => HabitDetail(habit: h, onToggle: (d) => _toggle(h, d)),
    ));
    if (action == 'delete') {
      setState(() => _habits.remove(h));
      _save();
    } else if (action == 'edit') {
      await _edit(h);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = today();
    final doneToday = _habits.where((h) => h.isDone(t)).length;
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                children: [
                  const Text('Today',
                      style: TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    _habits.isEmpty
                        ? 'Build your first habit'
                        : '$doneToday of ${_habits.length} habits done',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 14),
                  if (_habits.isNotEmpty)
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0, end: doneToday / _habits.length),
                      duration: const Duration(milliseconds: 500),
                      builder: (_, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                            value: v,
                            minHeight: 10,
                            color: _lime,
                            backgroundColor: _card),
                      ),
                    ),
                  const SizedBox(height: 18),
                  _WeekHeader(),
                  const SizedBox(height: 8),
                  if (_habits.isEmpty)
                    const _EmptyState()
                  else
                    ..._habits.map((h) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _HabitCard(
                            habit: h,
                            onToggle: (d) => _toggle(h, d),
                            onTap: () => _openDetail(h),
                          ),
                        )),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: _lime,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('New habit'),
      ),
    );
  }
}

class _WeekHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = today();
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(children: [
      const Expanded(child: SizedBox()),
      ...List.generate(7, (i) {
        final d = DateTime(t.year, t.month, t.day - 6 + i);
        return SizedBox(
          width: 34,
          child: Column(children: [
            Text(names[d.weekday - 1],
                style: TextStyle(
                    fontSize: 11,
                    color: i == 6 ? _lime : Colors.white38,
                    fontWeight: FontWeight.w700)),
            Text('${d.day}',
                style: TextStyle(
                    fontSize: 11, color: i == 6 ? _lime : Colors.white38)),
          ]),
        );
      }),
    ]);
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard(
      {required this.habit, required this.onToggle, required this.onTap});
  final Habit habit;
  final ValueChanged<DateTime> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = today();
    final h = habit;
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: h.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(h.icon, color: h.color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(h.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(Icons.local_fire_department,
                        size: 14, color: h.color),
                    Text(' ${h.currentStreak}',
                        style: TextStyle(color: h.color, fontSize: 12)),
                  ]),
                ],
              ),
            ),
            ...List.generate(7, (i) {
              final d = DateTime(t.year, t.month, t.day - 6 + i);
              final done = h.isDone(d);
              return SizedBox(
                width: 34,
                child: Center(
                  child: Semantics(
                    button: true,
                    label: '${h.name} day ${d.day}',
                    child: GestureDetector(
                      onTap: () => onToggle(d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        width: i == 6 ? 28 : 24,
                        height: i == 6 ? 28 : 24,
                        decoration: BoxDecoration(
                          color: done
                              ? h.color
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(7),
                          border: i == 6 && !done
                              ? Border.all(color: h.color, width: 1.5)
                              : null,
                        ),
                        child: done
                            ? const Icon(Icons.check,
                                size: 16, color: Colors.black87)
                            : null,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ]),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(children: [
        Icon(Icons.grid_view_rounded,
            size: 72, color: _lime.withValues(alpha: 0.35)),
        const SizedBox(height: 16),
        const Text('No habits yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text(
          'Start small — drink water, read 10 pages, stretch. Tap "New habit" to begin your grid.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Detail

class HabitDetail extends StatefulWidget {
  const HabitDetail({super.key, required this.habit, required this.onToggle});
  final Habit habit;
  final ValueChanged<DateTime> onToggle;
  @override
  State<HabitDetail> createState() => _HabitDetailState();
}

class _HabitDetailState extends State<HabitDetail> {
  @override
  Widget build(BuildContext context) {
    final h = widget.habit;
    final t = today();
    // 15 weeks ending this week, columns = weeks, rows = Mon..Sun.
    const weeks = 15;
    final lastMonday = DateTime(t.year, t.month, t.day - (t.weekday - 1));
    final start = DateTime(lastMonday.year, lastMonday.month,
        lastMonday.day - 7 * (weeks - 1));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(h.name),
        actions: [
          IconButton(
              tooltip: 'Edit habit',
              onPressed: () => Navigator.pop(context, 'edit'),
              icon: const Icon(Icons.edit_outlined)),
          IconButton(
            tooltip: 'Delete habit',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: Text('Delete "${h.name}"?'),
                  content: const Text('Its history will be removed.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                Navigator.pop(context, 'delete');
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(children: [
            _Metric('Current', '${h.currentStreak}', 'days', h.color),
            const SizedBox(width: 10),
            _Metric('Best', '${h.bestStreak}', 'days', h.color),
            const SizedBox(width: 10),
            _Metric('30-day', '${(h.rateLast(30) * 100).round()}', '%',
                h.color),
          ]),
          const SizedBox(height: 24),
          const Text('Activity',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Tap any past day to fix your history.',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: _card, borderRadius: BorderRadius.circular(18)),
            child: LayoutBuilder(builder: (context, c) {
              final cell = (c.maxWidth - (weeks - 1) * 4) / weeks;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(weeks, (w) {
                  return Padding(
                    padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : 4),
                    child: Column(
                      children: List.generate(7, (d) {
                        final day = DateTime(
                            start.year, start.month, start.day + w * 7 + d);
                        final future = day.isAfter(t);
                        final done = h.isDone(day);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: GestureDetector(
                            onTap: future
                                ? null
                                : () {
                                    widget.onToggle(day);
                                    setState(() {});
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: cell,
                              height: cell,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: future
                                    ? Colors.transparent
                                    : done
                                        ? h.color
                                        : Colors.white
                                            .withValues(alpha: 0.06),
                                border: day == t
                                    ? Border.all(color: Colors.white70)
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                }),
              );
            }),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: h.color,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: () {
              widget.onToggle(t);
              setState(() {});
            },
            icon: Icon(h.isDone(t) ? Icons.undo : Icons.check),
            label: Text(h.isDone(t) ? 'Undo today' : 'Mark today done'),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.unit, this.color);
  final String label, value, unit;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: _card, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 4),
          Text.rich(TextSpan(children: [
            TextSpan(
                text: value,
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            TextSpan(
                text: ' $unit',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ])),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- Editor

class HabitEditor extends StatefulWidget {
  const HabitEditor({super.key, this.habit});
  final Habit? habit;
  @override
  State<HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<HabitEditor> {
  late final _name = TextEditingController(text: widget.habit?.name ?? '');
  late int _color = widget.habit?.colorIndex ?? 0;
  late int _icon = widget.habit?.iconIndex ?? 0;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give your habit a name');
      return;
    }
    final h = widget.habit;
    Navigator.pop(
      context,
      Habit(
        id: h?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        colorIndex: _color,
        iconIndex: _icon,
        done: h?.done,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = palette[_color];
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.habit == null ? 'New habit' : 'Edit habit',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              key: const Key('habitName'),
              controller: _name,
              autofocus: widget.habit == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. Drink 8 glasses of water',
                errorText: _error,
                prefixIcon: Icon(habitIcons[_icon], color: color),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(palette.length, (i) {
                return GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: i == _color ? Colors.white : Colors.transparent,
                          width: 3),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            const Text('Icon', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(habitIcons.length, (i) {
                final sel = i == _icon;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _icon = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: sel
                          ? color.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: sel ? color : Colors.transparent),
                    ),
                    child: Icon(habitIcons[i],
                        color: sel ? color : Colors.white60),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(widget.habit == null ? 'Create habit' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
