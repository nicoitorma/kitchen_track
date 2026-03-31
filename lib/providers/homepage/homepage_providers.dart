import 'package:flutter/material.dart';

class HomepageProviders extends ChangeNotifier {
  int _currentTab = 0;
  int get currentTab => _currentTab;

  void navigateTo(int tab) {
    if (_currentTab == tab) return;
    _currentTab = tab;
    notifyListeners();
  }
}
