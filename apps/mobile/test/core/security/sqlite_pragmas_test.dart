import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/security/sqlcipher_helper.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('WAL dan busy_timeout aktif setelah pragma diterapkan', () async {
    final dir = await Directory.systemTemp.createTemp('secpat_pragma');
    final db = sqlite3.open('${dir.path}/plain.db');
    addTearDown(() {
      db.dispose();
      dir.deleteSync(recursive: true);
    });

    applySqlitePragmas(db);

    expect(db.select('PRAGMA journal_mode').single['journal_mode'], 'wal');
    expect(db.select('PRAGMA busy_timeout').single['timeout'], 5000);
  });
}
