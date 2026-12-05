import 'package:flutter_test/flutter_test.dart';
import 'package:vtrans_app/domain/models/app_config.dart';
import 'package:vtrans_app/ui/features/live_session/workspace_view_model.dart';
import 'package:vtrans_app/ui/features/settings/settings_view_model.dart';

import '../support.dart';

void main() {
  test(
    'settings recover corrupted storage and preserve value on failed save',
    () async {
      final store = MemoryConfigStore()..failLoad = true;
      final vm = SettingsViewModel(store);
      await vm.load();
      expect(vm.recovered, isTrue);
      expect(vm.config.demo, isTrue);
      store.failSave = true;
      expect(await vm.save(vm.config.copyWith(theme: 'dark')), isFalse);
      expect(vm.config.theme, 'system');
      expect(vm.saveFailed, isTrue);
      store.failSave = false;
      store.failLoad = false;
      expect(await vm.save(vm.config.copyWith(theme: 'dark')), isTrue);
      expect((await store.load())?.theme, 'dark');
      vm.dispose();
    },
  );
  test('unsafe config cannot be persisted even bypassing UI', () async {
    final store = MemoryConfigStore();
    final vm = SettingsViewModel(store);
    expect(await vm.save(const AppConfig(apiUrl: 'http://remote')), isFalse);
    expect(store.value, isNull);
    expect(await vm.save(const AppConfig(demo: false)), isFalse);
    vm.dispose();
  });
  test(
    'refresh resolves device active session and keeps selected session',
    () async {
      final repo = demoRepository();
      final vm = WorkspaceViewModel(repo);
      await vm.refresh();
      expect(vm.sessionId, vm.devices.first.activeSessionId);
      expect(vm.turns, hasLength(12));
      final created = await repo.saveSession(
        title: 'Second',
        mode: 'independent',
        historyTurns: 0,
      );
      await vm.refresh(selectSession: created.id);
      expect(vm.sessionId, created.id);
      expect(vm.turns, isEmpty);
      await vm.refresh();
      expect(vm.sessionId, created.id);
      vm.dispose();
      await repo.dispose();
    },
  );
}
