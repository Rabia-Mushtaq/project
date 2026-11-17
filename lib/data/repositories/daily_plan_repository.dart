import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/daily_plan_model.dart';

class DailyPlanRepository {
  final String fileName;
  DailyPlanState? _cache;

  DailyPlanRepository({this.fileName = 'cognivoice_daily_plan.json'});

  Future<DailyPlanState> load() async {
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final cached = _cache;
    if (cached != null && cached.date == todayKey) return cached;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$fileName');
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final parsed = DailyPlanState.fromJson(decoded);
        final state = parsed.date == todayKey ? parsed : parsed.forDate(todayKey);
        _cache = state;
        return state;
      }
    } catch (_) {}

    final fresh = DailyPlanState.today();
    _cache = fresh;
    return fresh;
  }

  Future<DailyPlanState> save(DailyPlanState state) async {
    _cache = state;
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(jsonEncode(state.toJson()));
    } catch (_) {}
    return state;
  }
}
