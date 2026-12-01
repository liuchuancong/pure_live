// This host is the deliberate bridge to tray_manager's deprecated legacy facade.
// ignore_for_file: deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:live_shell/live_shell.dart' show TrayAction, TrayIconState, TrayPointer;
import 'package:live_shell_desktop/live_shell_desktop.dart' show TrayManagerHost;
import 'package:tray_manager/legacy.dart' show Menu, MenuItem, TrayIconPosition, TrayListener, TrayManager;

class _RecordingTrayManager implements TrayManager {
  final icons = <String>[];
  final listeners = <TrayListener>[];
  Menu? menu;
  int popups = 0;

  @override
  void addListener(TrayListener listener) => listeners.add(listener);

  @override
  void removeListener(TrayListener listener) => listeners.remove(listener);

  @override
  Future<void> setContextMenu(Menu menu) async => this.menu = menu;

  @override
  Future<void> destroy() async {}

  @override
  Future<void> popUpContextMenu({bool bringAppToFront = false}) async => popups++;

  @override
  Future<void> setIcon(
    String iconPath, {
    bool isTemplate = false,
    TrayIconPosition iconPosition = TrayIconPosition.left,
    int iconSize = 18,
  }) async {
    icons.add(iconPath);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('an unavailable status falls back to idle instead of silently keeping the old icon', () async {
    final manager = _RecordingTrayManager();
    final host = TrayManagerHost(
      iconAssets: const {TrayIconState.idle: 'idle.png', TrayIconState.playing: 'playing.png'},
      manager: manager,
    );

    await host.setIcon(TrayIconState.playing);
    await host.setIcon(TrayIconState.recording);
    await host.setIcon(TrayIconState.idle);

    expect(manager.icons, ['playing.png', 'idle.png', 'idle.png']);
  });

  test('native clicks reach the shell and menu activation reaches the app', () async {
    final manager = _RecordingTrayManager();
    final host = TrayManagerHost(iconAssets: const {TrayIconState.idle: 'idle.png'}, manager: manager);
    final pointerEvents = expectLater(host.pointers, emitsInOrder([TrayPointer.click, TrayPointer.rightClick]));
    final selectionEvents = expectLater(host.selections, emits('recording.stop'));
    addTearDown(host.dispose);

    expect(await host.create(), isTrue);
    expect(manager.listeners, [host]);
    manager.listeners.single
      ..onTrayIconMouseDown()
      ..onTrayIconRightMouseDown()
      ..onTrayMenuItemClick(MenuItem(key: 'recording.stop'));

    await pointerEvents;
    await selectionEvents;
  });

  test('opening the menu uses the native popup after installing it', () async {
    final manager = _RecordingTrayManager();
    final host = TrayManagerHost(iconAssets: const {TrayIconState.idle: 'idle.png'}, manager: manager);
    addTearDown(host.dispose);
    await host.create();
    await host.setMenu(const [TrayAction(id: 'show', label: 'Show')]);

    await host.openMenu();

    expect(manager.menu, isNotNull);
    expect(manager.popups, 1);
  });
}
