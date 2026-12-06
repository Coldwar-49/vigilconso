import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vigiconso/data/app_database.dart';

AppDatabase newTestDatabase() => AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
