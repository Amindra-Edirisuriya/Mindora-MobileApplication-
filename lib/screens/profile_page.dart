import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/api_client.dart';
import '../services/profile_service.dart';
import '../theme/mindora_theme.dart';
import '../widgets/mindora_widgets.dart';

/// S10 More: profile, shortcuts, settings and log out.
///
/// This tab is built as soon as the app opens, so it also loads the saved
/// settings and applies them (timer lengths, dark mode) for every screen.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.service});

  final ProfileService? service;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileService _service = widget.service ?? ProfileService();
  Profile? _profile;
  Settings? _settings;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final profile = await _service.load();
      profile.settings.apply();
      if (mounted) {
        setState(() {
          _profile = profile;
          _settings = profile.settings;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  /// Applies the change right away; puts it back if the server refuses.
  Future<void> _update(Settings next) async {
    final before = _settings!;
    setState(() => _settings = next);
    next.apply();
    try {
      await _service.saveSettings(next);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _settings = before);
      before.apply();
      showMessage(context, e.message);
    }
  }

  Future<void> _pickMinutes({
    required String title,
    required int current,
    required List<int> options,
    required ValueChanged<int> onPicked,
  }) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: context.palette.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: serif(size: 20, color: context.palette.deep)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in options)
                    MChip(label: '$m min', selected: m == current, onTap: () => Navigator.pop(sheet, m)),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked != null && picked != current) onPicked(picked);
  }

  Future<void> _rename() async {
    final controller = TextEditingController(text: _profile!.fullName);
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Full name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || name == _profile!.fullName) return;
    try {
      await _service.rename(name);
      AppState.dataChanged(); // the dashboard greeting uses the name
      await _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to see your tasks.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Log out')),
        ],
      ),
    );
    if (yes == true) await AppState.logout();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final profile = _profile;
    final s = _settings;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          const ScreenHeader(title: 'More', subtitle: 'Profile and workspace'),
          if (profile == null && _error != null)
            ErrorView(message: _error!, onRetry: _load)
          else if (profile == null || s == null)
            const LoadingView()
          else ...[
            MCard(
              onTap: _rename,
              child: Row(
                children: [
                  IconTile(
                    size: 52,
                    child: Text(
                      profile.fullName.isEmpty ? '?' : profile.fullName[0].toUpperCase(),
                      style: serif(size: 22, color: p.deep),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.fullName, style: TextStyle(fontSize: 16, color: p.ink)),
                        Text(profile.email, style: TextStyle(fontSize: 12, color: p.muted)),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, size: 18, color: p.muted, semanticLabel: 'Edit name'),
                ],
              ),
            ),
            MCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: _MenuRow(
                icon: Icons.bar_chart_rounded,
                label: 'Productivity',
                onTap: () => AppState.tab.value = AppTab.stats,
              ),
            ),
            MCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  _SettingRow(
                    label: 'Focus length',
                    value: '${s.focusMinutes} min',
                    onTap: () => _pickMinutes(
                      title: 'Focus length',
                      current: s.focusMinutes,
                      options: const [15, 20, 25, 30, 45, 50, 60, 90],
                      onPicked: (m) => _update(s.copyWith(focusMinutes: m)),
                    ),
                  ),
                  _SettingRow(
                    label: 'Break length',
                    value: '${s.breakMinutes} min',
                    onTap: () => _pickMinutes(
                      title: 'Break length',
                      current: s.breakMinutes,
                      options: const [3, 5, 10, 15, 20],
                      onPicked: (m) => _update(s.copyWith(breakMinutes: m)),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Dark mode', style: TextStyle(color: p.ink)),
                    value: s.darkMode,
                    onChanged: (v) => _update(s.copyWith(darkMode: v)),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconTile(child: Icon(icon)),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(color: p.ink))),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(label, style: TextStyle(color: p.ink))),
            Text(value, style: TextStyle(fontSize: 13, color: p.muted)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
          ],
        ),
      ),
    );
  }
}
