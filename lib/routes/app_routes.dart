
import 'package:notebox/ui/home/home_page.dart';
import 'package:flutter/material.dart';


class AppRoutes {

  static const String home = '/home';
  static const String analysis = '/analysis';

  static Map<String, Widget Function(BuildContext)> routes = {
    home: (_) => const HomePage(),
  };
}
