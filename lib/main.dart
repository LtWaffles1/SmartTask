import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SmartTaskApp());
}

const _ink = Color(0xFF202A35);
const _muted = Color(0xFF84909B);
const _paper = Color(0xFFF7F8F6);
const _pointsPerTask = 10;

class SmartTaskTheme {
  const SmartTaskTheme({
    required this.name,
    required this.color,
    required this.softColor,
    required this.backgroundColor,
    required this.price,
  });

  final String name;
  final Color color;
  final Color softColor;
  final Color backgroundColor;
  final int price;
}

const _themes = [
  SmartTaskTheme(
    name: 'Sage',
    color: Color(0xFF367B59),
    softColor: Color(0xFFE9F4EC),
    backgroundColor: Color(0xFFEAF3E9),
    price: 0,
  ),
  SmartTaskTheme(
    name: 'Ocean',
    color: Color(0xFF276678),
    softColor: Color(0xFFE5F3F8),
    backgroundColor: Color(0xFFE5F1F4),
    price: 10,
  ),
  SmartTaskTheme(
    name: 'Sunset',
    color: Color(0xFFA95742),
    softColor: Color(0xFFFCEAE4),
    backgroundColor: Color(0xFFF9EAE5),
    price: 20,
  ),
  SmartTaskTheme(
    name: 'Violet',
    color: Color(0xFF6954A1),
    softColor: Color(0xFFEFEAFA),
    backgroundColor: Color(0xFFEFE9F7),
    price: 30,
  ),
];

class LocalUserProfile {
  const LocalUserProfile({required this.name, required this.email});

  final String name;
  final String email;
}

class _SavedProfiles {
  const _SavedProfiles({required this.profiles, required this.activeProfile});

  final List<LocalUserProfile> profiles;
  final LocalUserProfile? activeProfile;
}

class SmartTaskApp extends StatefulWidget {
  const SmartTaskApp({super.key});

  @override
  State<SmartTaskApp> createState() => _SmartTaskAppState();
}

class _SmartTaskAppState extends State<SmartTaskApp> {
  static const _nameKey = 'smarttask.profile.name';
  static const _emailKey = 'smarttask.profile.email';
  static const _profilesKey = 'smarttask.profiles';
  static const _activeEmailKey = 'smarttask.profile.activeEmail';

  late Future<_SavedProfiles> _profileLoad;
  List<LocalUserProfile> _profiles = [];
  LocalUserProfile? _profile;
  bool _profileInitialized = false;

  @override
  void initState() {
    super.initState();
    _profileLoad = _loadProfile();
  }

  Future<_SavedProfiles> _loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final storedProfiles = preferences.getString(_profilesKey);
    final profiles = <LocalUserProfile>[];
    if (storedProfiles != null) {
      final decodedProfiles = jsonDecode(storedProfiles);
      if (decodedProfiles is! List) {
        throw const FormatException('Saved accounts have an invalid format.');
      }
      for (final decodedProfile in decodedProfiles) {
        if (decodedProfile is! Map<String, dynamic> ||
            decodedProfile['name'] is! String ||
            decodedProfile['email'] is! String) {
          throw const FormatException('A saved account is incomplete.');
        }
        profiles.add(
          LocalUserProfile(
            name: decodedProfile['name'] as String,
            email: decodedProfile['email'] as String,
          ),
        );
      }
    }

    final legacyName = preferences.getString(_nameKey);
    final legacyEmail = preferences.getString(_emailKey);
    if (legacyName != null &&
        legacyName.isNotEmpty &&
        legacyEmail != null &&
        legacyEmail.isNotEmpty &&
        !profiles.any(
          (profile) => _emailKeyFor(profile.email) == _emailKeyFor(legacyEmail),
        )) {
      profiles.add(LocalUserProfile(name: legacyName, email: legacyEmail));
    }

    final activeEmail =
        preferences.getString(_activeEmailKey) ??
        (legacyName != null && legacyEmail != null ? legacyEmail : null);
    LocalUserProfile? activeProfile;
    for (final profile in profiles) {
      if (activeEmail != null &&
          _emailKeyFor(profile.email) == _emailKeyFor(activeEmail)) {
        activeProfile = profile;
        break;
      }
    }

    final profilesSaved = await preferences.setString(
      _profilesKey,
      jsonEncode(
        profiles
            .map((profile) => {'name': profile.name, 'email': profile.email})
            .toList(),
      ),
    );
    if (!profilesSaved) {
      throw StateError('Saved accounts could not be updated on this device.');
    }
    if (activeProfile == null) {
      await preferences.remove(_activeEmailKey);
    } else {
      final activeSaved = await preferences.setString(
        _activeEmailKey,
        activeProfile.email,
      );
      if (!activeSaved) {
        throw StateError('The active account could not be saved.');
      }
    }
    await preferences.remove(_nameKey);
    await preferences.remove(_emailKey);
    return _SavedProfiles(profiles: profiles, activeProfile: activeProfile);
  }

  String _emailKeyFor(String email) => email.trim().toLowerCase();

  Future<void> _saveProfiles(
    SharedPreferences preferences,
    List<LocalUserProfile> profiles,
  ) async {
    final saved = await preferences.setString(
      _profilesKey,
      jsonEncode(
        profiles
            .map((profile) => {'name': profile.name, 'email': profile.email})
            .toList(),
      ),
    );
    if (!saved) {
      throw StateError('Accounts could not be saved on this device.');
    }
  }

  Future<void> _signIn(LocalUserProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    final updatedProfiles = [..._profiles];
    final existingIndex = updatedProfiles.indexWhere(
      (savedProfile) =>
          _emailKeyFor(savedProfile.email) == _emailKeyFor(profile.email),
    );
    if (existingIndex == -1) {
      updatedProfiles.add(profile);
    } else {
      updatedProfiles[existingIndex] = profile;
    }
    await _saveProfiles(preferences, updatedProfiles);
    final activeSaved = await preferences.setString(
      _activeEmailKey,
      profile.email,
    );
    if (!activeSaved) {
      throw StateError('The active account could not be saved.');
    }
    if (mounted) {
      setState(() {
        _profiles = updatedProfiles;
        _profile = profile;
        _profileInitialized = true;
      });
    }
  }

  Future<void> _selectProfile(LocalUserProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    final activeSaved = await preferences.setString(
      _activeEmailKey,
      profile.email,
    );
    if (!activeSaved) {
      throw StateError('The active account could not be saved.');
    }
    if (mounted) {
      setState(() {
        _profile = profile;
        _profileInitialized = true;
      });
    }
  }

  Future<void> _signOut() async {
    final preferences = await SharedPreferences.getInstance();
    final activeEmailRemoved = await preferences.remove(_activeEmailKey);
    if (!activeEmailRemoved) {
      throw StateError('The active account could not be switched.');
    }
    if (mounted) {
      setState(() {
        _profile = null;
        _profileInitialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartTask',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _themes.first.color,
          surface: _paper,
        ),
        fontFamily: 'Roboto',
      ),
      home: FutureBuilder<_SavedProfiles>(
        future: _profileLoad,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ProfileLoadError(
              error: snapshot.error!,
              onRetry: () => setState(() => _profileLoad = _loadProfile()),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!_profileInitialized) {
            _profiles = snapshot.data!.profiles;
            _profile = snapshot.data!.activeProfile;
            _profileInitialized = true;
          }
          final profile = _profile;
          if (profile == null) {
            return LocalProfilePage(
              profiles: _profiles,
              onSignIn: _signIn,
              onSelectProfile: _selectProfile,
            );
          }
          return TaskHomePage(profile: profile, onSignOut: _signOut);
        },
      ),
    );
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 40, color: _ink),
              const SizedBox(height: 12),
              const Text(
                'Could not load your local profile.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text('$error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeDataLoadError extends StatelessWidget {
  const _HomeDataLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 40, color: _ink),
              const SizedBox(height: 12),
              const Text(
                'Could not load your saved app data.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text('$error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    );
  }
}

class LocalProfilePage extends StatefulWidget {
  const LocalProfilePage({
    required this.profiles,
    required this.onSignIn,
    required this.onSelectProfile,
    super.key,
  });

  final List<LocalUserProfile> profiles;
  final Future<void> Function(LocalUserProfile profile) onSignIn;
  final Future<void> Function(LocalUserProfile profile) onSelectProfile;

  @override
  State<LocalProfilePage> createState() => _LocalProfilePageState();
}

class _LocalProfilePageState extends State<LocalProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSaving = false;

  Future<void> _selectProfile(LocalUserProfile profile) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSelectProfile(profile);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open this account: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSignIn(
        LocalUserProfile(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(26),
              shrinkWrap: true,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _ink,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: Color(0xFFB7E4C7),
                    size: 34,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Welcome to SmartTask',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.profiles.isEmpty
                      ? 'Create your local profile to get started.'
                      : 'Choose an account or add another one.',
                  style: TextStyle(color: _muted, fontSize: 14),
                ),
                if (widget.profiles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Your accounts',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...widget.profiles.map(
                    (profile) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        key: ValueKey('saved-account-${profile.email}'),
                        enabled: !_isSaving,
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE9F4EC),
                          child: Text(
                            _initials(profile.name),
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(profile.name),
                        subtitle: Text(profile.email),
                        trailing: const Icon(Icons.arrow_forward_rounded),
                        onTap: () => _selectProfile(profile),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                  const Text(
                    'Add another account',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 26),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        key: const ValueKey('profile-name'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const ValueKey('profile-email'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(email)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _isSaving ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: _ink,
                            foregroundColor: Colors.white,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  widget.profiles.isEmpty
                                      ? 'Continue'
                                      : 'Add account',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Accounts are saved only on this device. They are not password-protected and do not sync across devices.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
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
  bool pointsAwarded = false;
}

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({
    required this.profile,
    required this.onSignOut,
    super.key,
  });

  final LocalUserProfile profile;
  final Future<void> Function() onSignOut;

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  static const _savedDataKeyPrefix = 'smarttask.data.';

  final List<TaskItem> _tasks = [];
  final Set<String> _ownedThemes = {'Sage'};
  Future<void> _saveQueue = Future<void>.value();
  late Future<void> _homeDataLoad;
  int _selectedPage = 0;
  int _points = 0;
  String _taskFilter = 'All';
  String _activeThemeName = 'Sage';
  bool _isDarkMode = false;

  String get _savedDataKey =>
      '$_savedDataKeyPrefix${widget.profile.email.trim().toLowerCase()}';

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  SmartTaskTheme get _activeTheme =>
      _themes.firstWhere((theme) => theme.name == _activeThemeName);
  bool get _isDark => _isDarkMode;
  Color get _textColor =>
      _isDark ? const Color(0xFFF2F4F2) : _ink;
  Color get _secondaryTextColor =>
      _isDark ? const Color(0xFFB5C0C6) : _muted;
  Color get _surfaceColor =>
      _isDark ? const Color(0xFF202C35) : Colors.white;
  Color get _borderColor =>
      _isDark ? const Color(0xFF3B4A54) : const Color(0xFFEEF0ED);
  Color get _themeSoftColor => _isDark
      ? Color.alphaBlend(
          _activeTheme.color.withValues(alpha: 0.25),
          _surfaceColor,
        )
      : _activeTheme.softColor;
  Color get _pageBackgroundColor => _isDark
      ? Color.alphaBlend(
          _activeTheme.color.withValues(alpha: 0.2),
          const Color(0xFF121A20),
        )
      : _activeTheme.backgroundColor;
  Color get _themeAccentColor => _isDark
      ? Color.lerp(_activeTheme.color, Colors.white, 0.35)!
      : _activeTheme.color;
  Color get _onAccentColor => ThemeData.estimateBrightnessForColor(
        _activeTheme.color,
      ) ==
      Brightness.dark
      ? Colors.white
      : _ink;

  @override
  void initState() {
    super.initState();
    _homeDataLoad = _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(_savedDataKey);
    if (savedData == null) return;

    final decoded = jsonDecode(savedData);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved app data has an invalid format.');
    }

    final savedTasks = decoded['tasks'];
    final savedPoints = decoded['points'];
    final savedOwnedThemes = decoded['ownedThemes'];
    final savedActiveTheme = decoded['activeTheme'];
    if (savedTasks is! List ||
        savedPoints is! int ||
        savedPoints < 0 ||
        savedOwnedThemes is! List ||
        savedActiveTheme is! String) {
      throw const FormatException('Saved app data is incomplete.');
    }

    final loadedTasks = savedTasks.map(_taskFromJson).toList();
    final loadedOwnedThemes = <String>{};
    for (final name in savedOwnedThemes) {
      if (name is! String) {
        throw const FormatException('Saved theme data is invalid.');
      }
      loadedOwnedThemes.add(name);
    }
    if (!loadedOwnedThemes.contains('Sage') ||
        !_themes.any((theme) => theme.name == savedActiveTheme) ||
        !loadedOwnedThemes.contains(savedActiveTheme)) {
      throw const FormatException('Saved theme data is invalid.');
    }

    _tasks
      ..clear()
      ..addAll(loadedTasks);
    _points = savedPoints;
    _ownedThemes
      ..clear()
      ..addAll(loadedOwnedThemes);
    _activeThemeName = savedActiveTheme;
    final savedDarkMode = decoded['darkMode'];
    if (savedDarkMode != null && savedDarkMode is! bool) {
      throw const FormatException('Saved appearance setting is invalid.');
    }
    _isDarkMode = savedDarkMode as bool? ?? false;
  }

  TaskItem _taskFromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('A saved task has an invalid format.');
    }
    final title = value['title'];
    final category = value['category'];
    final dueDate = value['dueDate'];
    final time = value['time'];
    final isComplete = value['isComplete'];
    final pointsAwarded = value['pointsAwarded'];
    if (title is! String ||
        category is! String ||
        dueDate is! String ||
        time is! String ||
        isComplete is! bool ||
        pointsAwarded is! bool) {
      throw const FormatException('A saved task is incomplete.');
    }

    final task = TaskItem(
      title: title,
      category: category,
      dueDate: DateTime.parse(dueDate),
      time: time,
      isComplete: isComplete,
    );
    task.pointsAwarded = pointsAwarded;
    return task;
  }

  void _queueHomeDataSave() {
    final snapshot = jsonEncode({
      'tasks': _tasks
          .map(
            (task) => {
              'title': task.title,
              'category': task.category,
              'dueDate': task.dueDate.toIso8601String(),
              'time': task.time,
              'isComplete': task.isComplete,
              'pointsAwarded': task.pointsAwarded,
            },
          )
          .toList(),
      'points': _points,
      'ownedThemes': _ownedThemes.toList(),
      'activeTheme': _activeThemeName,
      'darkMode': _isDarkMode,
    });

    _saveQueue = _saveQueue
        .then((_) async {
          final preferences = await SharedPreferences.getInstance();
          final saved = await preferences.setString(_savedDataKey, snapshot);
          if (!saved) {
            throw StateError(
              'Your app data could not be saved on this device.',
            );
          }
        })
        .catchError((Object error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not save your app data: $error')),
            );
          }
        });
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
      builder: (context) => Theme(
        data: _appThemeData(Theme.of(this.context)),
        child: AddTaskSheet(initialDate: _today),
      ),
    );
    if (task != null && mounted) {
      setState(() {
        _tasks.add(task);
        _selectedPage = 1;
        _taskFilter = 'All';
      });
      _queueHomeDataSave();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task added to your list')));
    }
  }

  void _toggleTask(TaskItem task) {
    var earnedPoints = false;
    setState(() {
      task.isComplete = !task.isComplete;
      if (task.isComplete && !task.pointsAwarded) {
        task.pointsAwarded = true;
        _points += _pointsPerTask;
        earnedPoints = true;
      }
    });
    _queueHomeDataSave();
    if (earnedPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task completed! +$_pointsPerTask points'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _signOut() async {
    try {
      await _saveQueue;
      await widget.onSignOut();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not sign out: $error')));
      }
    }
  }

  void _buyOrApplyTheme(SmartTaskTheme theme) {
    if (_ownedThemes.contains(theme.name)) {
      setState(() => _activeThemeName = theme.name);
      _queueHomeDataSave();
      return;
    }

    if (_points < theme.price) return;

    setState(() {
      _points -= theme.price;
      _ownedThemes.add(theme.name);
      _activeThemeName = theme.name;
    });
    _queueHomeDataSave();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${theme.name} theme unlocked and applied')),
    );
  }

  void _toggleDarkMode() {
    setState(() => _isDarkMode = !_isDarkMode);
    _queueHomeDataSave();
  }

  ThemeData _appThemeData(ThemeData base) {
    final brightness = _isDark ? Brightness.dark : Brightness.light;
    return base.copyWith(
      brightness: brightness,
      scaffoldBackgroundColor: _pageBackgroundColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _activeTheme.color,
        brightness: brightness,
        surface: _surfaceColor,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: _textColor,
        displayColor: _textColor,
      ),
      dividerColor: _borderColor,
      cardTheme: CardThemeData(color: _surfaceColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _homeDataLoad,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _HomeDataLoadError(
            error: snapshot.error!,
            onRetry: () => setState(() => _homeDataLoad = _loadHomeData()),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildHome();
      },
    );
  }

  Widget _buildHome() {
    final pages = [
      _buildTodayPage(),
      _buildTasksPage(),
      _buildInsightsPage(),
      _buildStorePage(),
    ];

    return Theme(
      data: _appThemeData(Theme.of(context)),
      child: Scaffold(
        key: const ValueKey('home-scaffold'),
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
          backgroundColor: _activeTheme.color,
          foregroundColor: _onAccentColor,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New task'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedPage,
          onDestinationSelected: (index) {
            setState(() => _selectedPage = index);
          },
          backgroundColor: _surfaceColor,
          indicatorColor: _themeSoftColor,
          destinations: const [
            NavigationDestination(
              key: ValueKey('nav-today'),
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny_rounded),
              label: 'Today',
            ),
            NavigationDestination(
              key: ValueKey('nav-tasks'),
              icon: Icon(Icons.checklist_rounded),
              label: 'Tasks',
            ),
            NavigationDestination(
              key: ValueKey('nav-progress'),
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Progress',
            ),
            NavigationDestination(
              key: ValueKey('nav-store'),
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Store',
            ),
          ],
        ),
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
              color: _themeAccentColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.bolt_rounded,
              color: _onAccentColor,
              size: 25,
            ),
          ),
          const SizedBox(width: 11),
          Text(
            'SmartTask',
            style: TextStyle(
              color: _textColor,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          Text(
            '$weekday, $month ${now.day}',
            style: TextStyle(
              color: _secondaryTextColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          PopupMenuButton<String>(
            tooltip: 'Account menu',
            onSelected: (value) {
              if (value == 'switchAccount') _signOut();
              if (value == 'toggleDarkMode') _toggleDarkMode();
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.profile.name,
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.profile.email,
                      style: TextStyle(
                        color: _secondaryTextColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'toggleDarkMode',
                child: Row(
                  children: [
                    Icon(
                      _isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                    ),
                    const SizedBox(width: 10),
                    Text(_isDark ? 'Use light mode' : 'Use dark mode'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'switchAccount',
                child: Text('Switch account'),
              ),
            ],
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _themeSoftColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  _initials(widget.profile.name),
                  style: TextStyle(
                    color: _themeAccentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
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
        Text(
          'Good morning, ${widget.profile.name}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _textColor,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'A fresh day to make progress.',
          style: TextStyle(color: _secondaryTextColor, fontSize: 14),
        ),
        const SizedBox(height: 23),
        _buildDailySummary(),
        const SizedBox(height: 29),
        Row(
          children: [
            Text(
              'Today’s tasks',
              style: TextStyle(
                color: _textColor,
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
              child: Text(
                'See all',
                style: TextStyle(
                  color: _themeAccentColor,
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
        color: _activeTheme.color,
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
                  child: Text(
                    'YOUR DAILY FOCUS',
                    style: TextStyle(
                      color: _themeSoftColor,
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
                  style: TextStyle(color: Colors.white70, fontSize: 13),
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
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _themeSoftColor,
                  ),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 5),
          child: Text(
            'Your tasks',
            style: TextStyle(
              color: _textColor,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Text(
            'Keep everything important in one place.',
            style: TextStyle(color: _secondaryTextColor, fontSize: 14),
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
                  color: selected ? _onAccentColor : _secondaryTextColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                backgroundColor: _surfaceColor,
                selectedColor: _activeTheme.color,
                side: BorderSide(
                  color: selected ? _activeTheme.color : _borderColor,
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
    final rate = _tasks.isEmpty ? 0.0 : completed / _tasks.length;
    final upcoming = _tasks
        .where((task) => task.dueDate.isAfter(_today))
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      children: [
        Text(
          'Your progress',
          style: TextStyle(
            color: _textColor,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Your task stats and earned points at a glance.',
          style: TextStyle(color: _secondaryTextColor, fontSize: 14),
        ),
        const SizedBox(height: 23),
        _buildPointsBalance(),
        const SizedBox(height: 23),
        Text(
          'Task stats',
          style: TextStyle(
            color: _textColor,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        _buildStatsBoard(
          completed: completed,
          open: _tasks.length - completed,
          upcoming: upcoming,
        ),
        const SizedBox(height: 23),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _themeSoftColor,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ALL-TIME COMPLETION',
                      style: TextStyle(
                        color: _themeAccentColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${(rate * 100).round()}%',
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 38,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completed tasks completed so far',
                      style: TextStyle(
                        color: _secondaryTextColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.auto_awesome_rounded,
                color: _themeAccentColor,
                size: 42,
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Text(
          'A little reminder',
          style: TextStyle(
            color: _textColor,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        _buildTipCard(),
      ],
    );
  }

  Widget _buildStatsBoard({
    required int completed,
    required int open,
    required int upcoming,
  }) {
    final stats = [
      (Icons.list_alt_rounded, '${_tasks.length}', 'Total tasks'),
      (Icons.check_circle_outline_rounded, '$completed', 'Completed'),
      (Icons.pending_actions_rounded, '$open', 'To do'),
      (Icons.upcoming_rounded, '$upcoming', 'Upcoming'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (icon, value, label) in stats)
              SizedBox(
                width: width,
                child: _buildStatCard(
                  icon: icon,
                  value: value,
                  label: label,
                  color: _themeSoftColor,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPointsBalance() {
    return Container(
      key: const ValueKey('points-balance'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _activeTheme.color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _themeSoftColor,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.stars_rounded, color: _themeAccentColor),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR POINTS',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$_points points',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _selectedPage = 3),
            child: Text(
              'Visit store',
              style: TextStyle(
                color: _themeSoftColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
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
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: _themeAccentColor),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              color: _textColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: _secondaryTextColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildStorePage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
      children: [
        Text(
          'SmartTask store',
          style: TextStyle(
            color: _textColor,
            fontSize: 27,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'See each look, then equip one to recolor the whole app.',
          style: TextStyle(color: _secondaryTextColor, fontSize: 14),
        ),
        const SizedBox(height: 20),
        _buildPointsBalance(),
        const SizedBox(height: 24),
        Text(
          'Color themes',
          style: TextStyle(
            color: _textColor,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 11),
        ..._themes.map(_buildThemeCard),
      ],
    );
  }

  Widget _buildThemeCard(SmartTaskTheme theme) {
    final isOwned = _ownedThemes.contains(theme.name);
    final isActive = _activeThemeName == theme.name;
    final canAfford = _points >= theme.price;
    final buttonLabel = isActive
        ? 'Equipped'
        : isOwned
        ? 'Apply'
        : canAfford
        ? 'Unlock · ${theme.price} pts'
        : 'Need ${theme.price} pts';
    final themeSoftColor = _isDark
        ? Color.alphaBlend(
            theme.color.withValues(alpha: 0.26),
            _surfaceColor,
          )
        : theme.softColor;

    return Container(
      key: ValueKey('store-theme-${theme.name}'),
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isActive
            ? _isDark
                  ? Color.alphaBlend(
                      theme.color.withValues(alpha: 0.22),
                      _surfaceColor,
                    )
                  : theme.backgroundColor
            : _surfaceColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isActive ? theme.color : _borderColor,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: theme.color,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.palette_outlined,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  theme.name,
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isActive
                      ? 'Active · background + accents'
                      : 'Background + accent colors',
                  style: TextStyle(
                    color: _secondaryTextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            key: ValueKey('store-action-${theme.name}'),
            onPressed: isActive || (!isOwned && !canAfford)
                ? null
                : () => _buyOrApplyTheme(theme),
            style: FilledButton.styleFrom(
              foregroundColor: isActive ? _onAccentColor : theme.color,
              backgroundColor: isActive ? theme.color : themeSoftColor,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(
              buttonLabel,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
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
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _borderColor),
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
                color: task.isComplete
                    ? _activeTheme.color
                    : Colors.transparent,
                border: Border.all(
                  color: task.isComplete
                      ? _activeTheme.color
                      : _borderColor,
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
                    color: task.isComplete
                        ? _secondaryTextColor
                        : _textColor,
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
                      style: TextStyle(
                        color: _secondaryTextColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            task.time,
            style: TextStyle(
              color: _secondaryTextColor,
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
        color: _themeSoftColor,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: _themeAccentColor,
            size: 21,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart tip',
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Break big tasks into smaller steps to make them easier to start.',
                  style: TextStyle(
                    color: _secondaryTextColor,
                    fontSize: 12,
                    height: 1.4,
                  ),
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
            decoration: BoxDecoration(
              color: _themeSoftColor,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.task_alt_rounded, color: _themeAccentColor),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondaryTextColor, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _countBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _themeSoftColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: _themeAccentColor,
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
    final (lightBackground, lightForeground) = switch (category) {
      'Personal' => (const Color(0xFFFFF1DF), const Color(0xFFAA6C19)),
      'Learning' => (const Color(0xFFECE8FA), const Color(0xFF6D56A8)),
      _ => (const Color(0xFFE6F0FA), const Color(0xFF4D7199)),
    };
    if (_isDark) {
      return (
        Color.alphaBlend(
          lightForeground.withValues(alpha: 0.24),
          _surfaceColor,
        ),
        Color.lerp(lightForeground, Colors.white, 0.45)!,
      );
    }
    return (lightBackground, lightForeground);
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
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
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
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Create a task',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'What would you like to get done?',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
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
                    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    minimumSize: const Size.fromHeight(49),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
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
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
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

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length > 1) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  return name.trim().substring(0, 1).toUpperCase();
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
