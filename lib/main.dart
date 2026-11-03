import 'package:flutter/material.dart';

void main() {
  runApp(const SmartTaskApp());
}

const _ink = Color(0xFF202A35);
const _muted = Color(0xFF84909B);
const _paper = Color(0xFFF7F8F6);
const _green = Color(0xFFB7E4C7);
const _greenDark = Color(0xFF367B59);

class SmartTaskApp extends StatelessWidget {
  const SmartTaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartTask',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _greenDark,
          surface: _paper,
        ),
        fontFamily: 'Roboto',
      ),
      home: const TaskHomePage(),
    );
  }
}

class TaskItem {
  TaskItem({
    required this.title,
    required this.category,
    required this.dueDate,
    required this.time,
    this.isComplete = false,
  });

  final String title;
  final String category;
  final DateTime dueDate;
  final String time;
  bool isComplete;
}

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({super.key});

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  late final List<TaskItem> _tasks;
  int _selectedPage = 0;
  String _taskFilter = 'All';

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    _tasks = [
      TaskItem(
        title: 'Review project brief',
        category: 'Work',
        dueDate: _today,
        time: '09:30 AM',
        isComplete: true,
      ),
      TaskItem(
        title: 'Prepare presentation slides',
        category: 'Work',
        dueDate: _today,
        time: '11:00 AM',
      ),
      TaskItem(
        title: 'Pick up groceries',
        category: 'Personal',
        dueDate: _today,
        time: '01:30 PM',
      ),
      TaskItem(
        title: 'Read 20 pages',
        category: 'Learning',
        dueDate: _today,
        time: '06:00 PM',
      ),
      TaskItem(
        title: 'Plan next week',
        category: 'Personal',
        dueDate: _today.add(const Duration(days: 2)),
        time: '10:00 AM',
      ),
    ];
  }

  int get _completedToday => _tasks
      .where((task) => DateUtils.isSameDay(task.dueDate, _today))
      .where((task) => task.isComplete)
      .length;

  int get _todayCount =>
      _tasks.where((task) => DateUtils.isSameDay(task.dueDate, _today)).length;

  List<TaskItem> get _visibleTasks {
    if (_selectedPage == 0) {
      return _tasks
          .where((task) => DateUtils.isSameDay(task.dueDate, _today))
          .toList();
    }

    switch (_taskFilter) {
      case 'Today':
        return _tasks
            .where((task) => DateUtils.isSameDay(task.dueDate, _today))
            .toList();
      case 'Upcoming':
        return _tasks.where((task) => task.dueDate.isAfter(_today)).toList();
      case 'Completed':
        return _tasks.where((task) => task.isComplete).toList();
      default:
        return _tasks;
    }
  }

  Future<void> _openAddTask() async {
    final task = await showModalBottomSheet<TaskItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddTaskSheet(initialDate: _today),
    );
    if (task != null && mounted) {
      setState(() {
        _tasks.add(task);
        _selectedPage = 1;
        _taskFilter = 'All';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task added to your list')));
    }
  }

  void _toggleTask(TaskItem task) {
    setState(() => task.isComplete = !task.isComplete);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_buildTodayPage(), _buildTasksPage(), _buildInsightsPage()];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                _buildHeader(),
                Expanded(child: pages[_selectedPage]),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTask,
        backgroundColor: _ink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedPage,
        onDestinationSelected: (index) {
          setState(() => _selectedPage = index);
        },
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE7F4EB),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.wb_sunny_outlined),
            selectedIcon: Icon(Icons.wb_sunny_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Progress',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final weekday = _weekdayName(now.weekday);
    final month = _monthName(now.month);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.bolt_rounded, color: _green, size: 25),
          ),
          const SizedBox(width: 11),
          const Text(
            'SmartTask',
            style: TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          Text(
            '$weekday, $month ${now.day}',
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFEAEDE9),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                'A',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayPage() {
    final todayTasks =
        _tasks
            .where((task) => DateUtils.isSameDay(task.dueDate, _today))
            .toList()
          ..sort((a, b) {
            if (a.isComplete != b.isComplete) return a.isComplete ? 1 : -1;
            return a.time.compareTo(b.time);
          });

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      children: [
        const Text(
          'Good morning, Alex',
          style: TextStyle(
            color: _ink,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'A fresh day to make progress.',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
        const SizedBox(height: 23),
        _buildDailySummary(),
        const SizedBox(height: 29),
        Row(
          children: [
            const Text(
              'Today’s tasks',
              style: TextStyle(
                color: _ink,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 9),
            _countBadge(todayTasks.length),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() => _selectedPage = 1),
              child: const Text(
                'See all',
                style: TextStyle(
                  color: _greenDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (todayTasks.isEmpty)
          _buildEmptyState(
            'You’re all caught up!',
            'Add a task to plan your day.',
          )
        else
          ...todayTasks.map((task) => _buildTaskCard(task)),
        const SizedBox(height: 15),
        _buildTipCard(),
      ],
    );
  }

  Widget _buildDailySummary() {
    final total = _todayCount;
    final completed = _completedToday;
    final progress = total == 0 ? 0.0 : completed / total;

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'YOUR DAILY FOCUS',
                    style: TextStyle(
                      color: _green,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                Text(
                  '$completed of $total tasks done',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Keep the momentum going.',
                  style: TextStyle(color: Color(0xFFB8C0C7), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 78,
            height: 78,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  valueColor: const AlwaysStoppedAnimation<Color>(_green),
                  strokeCap: StrokeCap.round,
                ),
                Center(
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksPage() {
    const filters = ['All', 'Today', 'Upcoming', 'Completed'];
    final tasks = _visibleTasks
      ..sort((a, b) {
        if (a.isComplete != b.isComplete) return a.isComplete ? 1 : -1;
        return a.dueDate.compareTo(b.dueDate);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 8, 24, 5),
          child: Text(
            'Your tasks',
            style: TextStyle(
              color: _ink,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Text(
            'Keep everything important in one place.',
            style: TextStyle(color: _muted, fontSize: 14),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = filters[index];
              final selected = filter == _taskFilter;
              return ChoiceChip(
                label: Text(filter),
                selected: selected,
                onSelected: (_) => setState(() => _taskFilter = filter),
                showCheckmark: false,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: Colors.white,
                selectedColor: _ink,
                side: BorderSide(
                  color: selected ? _ink : const Color(0xFFE8EBE7),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: tasks.isEmpty
              ? _buildEmptyState(
                  'Nothing here yet',
                  'Tasks matching this filter will show up here.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                  children: [...tasks.map((task) => _buildTaskCard(task))],
                ),
        ),
      ],
    );
  }

  Widget _buildInsightsPage() {
    final completed = _tasks.where((task) => task.isComplete).length;
    final remaining = _tasks.length - completed;
    final rate = _tasks.isEmpty ? 0.0 : completed / _tasks.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      children: [
        const Text(
          'Your progress',
          style: TextStyle(
            color: _ink,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Small steps add up. Here’s your snapshot.',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
        const SizedBox(height: 23),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFE9F4EC),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ALL-TIME COMPLETION',
                      style: TextStyle(
                        color: _greenDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${(rate * 100).round()}%',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 38,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completed tasks completed so far',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.auto_awesome_rounded,
                color: _greenDark,
                size: 42,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.check_circle_outline_rounded,
                value: '$completed',
                label: 'Completed',
                color: const Color(0xFFE9F4EC),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.pending_actions_rounded,
                value: '$remaining',
                label: 'In progress',
                color: const Color(0xFFFFF1DF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Text(
          'A little reminder',
          style: TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        _buildTipCard(),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: _greenDark),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task) {
    final colors = _categoryStyle(task.category);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFEEF0ED)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _toggleTask(task),
            tooltip: task.isComplete ? 'Mark incomplete' : 'Mark complete',
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.isComplete ? _greenDark : Colors.transparent,
                border: Border.all(
                  color: task.isComplete ? _greenDark : const Color(0xFFD4DAD5),
                  width: 1.6,
                ),
              ),
              child: task.isComplete
                  ? const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: task.isComplete ? _muted : _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    decoration: task.isComplete
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.$1,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        task.category,
                        style: TextStyle(
                          color: colors.$2,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _taskDateLabel(task.dueDate),
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            task.time,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F7),
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: _greenDark, size: 21),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart tip',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Break big tasks into smaller steps to make them easier to start.',
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 55),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFE9F4EC),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.task_alt_rounded, color: _greenDark),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F4EC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: _greenDark,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  String _taskDateLabel(DateTime date) {
    if (DateUtils.isSameDay(date, _today)) return 'Today';
    if (DateUtils.isSameDay(date, _today.add(const Duration(days: 1)))) {
      return 'Tomorrow';
    }
    return '${_monthName(date.month)} ${date.day}';
  }

  (Color, Color) _categoryStyle(String category) {
    switch (category) {
      case 'Personal':
        return (const Color(0xFFFFF1DF), const Color(0xFFAA6C19));
      case 'Learning':
        return (const Color(0xFFECE8FA), const Color(0xFF6D56A8));
      default:
        return (const Color(0xFFE6F0FA), const Color(0xFF4D7199));
    }
  }
}

class AddTaskSheet extends StatefulWidget {
  const AddTaskSheet({required this.initialDate, super.key});

  final DateTime initialDate;

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String _category = 'Work';
  late DateTime _dueDate = widget.initialDate;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (selected != null && mounted) {
      setState(() => _dueDate = selected);
    }
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      TaskItem(
        title: _titleController.text.trim(),
        category: _category,
        dueDate: _dueDate,
        time: 'Anytime',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 22,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9DEDA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Create a task',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'What would you like to get done?',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Task name',
                    hintText: 'e.g. Plan the weekend',
                    filled: true,
                    fillColor: _paper,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a task name'
                      : null,
                ),
                const SizedBox(height: 13),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: _paper,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const ['Work', 'Personal', 'Learning']
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 13),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  label: Text(
                    'Due ${_monthName(_dueDate.month)} ${_dueDate.day}, ${_dueDate.year}',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    minimumSize: const Size.fromHeight(49),
                    side: const BorderSide(color: Color(0xFFE5E9E5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 51,
                  child: FilledButton(
                    onPressed: _saveTask,
                    style: FilledButton.styleFrom(
                      backgroundColor: _ink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Add task',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _weekdayName(int weekday) {
  const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[weekday - 1];
}

String _monthName(int month) {
  const names = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[month - 1];
}
