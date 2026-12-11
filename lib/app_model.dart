import 'package:flutter/widgets.dart';

class AppModel extends ChangeNotifier {
  bool dark = true;
  int tab = 0;
  int? focusTaskId;

  void toggleTheme() {
    dark = !dark;
    notifyListeners();
  }

  void setTab(int index) {
    tab = index;
    notifyListeners();
  }

  void focusOn(int taskId) {
    focusTaskId = taskId;
    tab = 2;
    notifyListeners();
  }
}

class AppModelScope extends InheritedNotifier<AppModel> {
  const AppModelScope({
    super.key,
    required AppModel model,
    required super.child,
  }) : super(notifier: model);

  static AppModel of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppModelScope>();
    assert(scope != null, 'AppModelScope tidak ditemukan.');
    return scope!.notifier!;
  }
}
