import 'package:flutter/material.dart';

import 'screens/home.dart';

typedef ScreenBuilder = Widget Function();

/// 라우트 이름 → 화면. 목업의 R 객체.
final Map<String, ScreenBuilder> routes = {'home': () => const HomeScreen()};
