import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final bool soundOn;
  final bool hapticsOn;

  const SettingsState({required this.soundOn, required this.hapticsOn});

  SettingsState copyWith({bool? soundOn, bool? hapticsOn}) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    hapticsOn: hapticsOn ?? this.hapticsOn,
  );
}

class SettingsNotifier extends Notifier<SettingsState> {
  static const _soundKey = 'settings_sound_on';
  static const _hapticsKey = 'settings_haptics_on';

  @override
  SettingsState build() {
    _load();
    return const SettingsState(soundOn: true, hapticsOn: true);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = SettingsState(
        soundOn: prefs.getBool(_soundKey) ?? true,
        hapticsOn: prefs.getBool(_hapticsKey) ?? true,
      );
    } catch (_) {}
  }

  Future<void> setSound(bool value) async {
    state = state.copyWith(soundOn: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundKey, value);
    } catch (_) {}
  }

  Future<void> setHaptics(bool value) async {
    state = state.copyWith(hapticsOn: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_hapticsKey, value);
    } catch (_) {}
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
