// Brokercut: broker pay transparency for owner-operators.
// Copyright (C) 2026 Brokercut contributors
//
// This program is free software: you can redistribute it and/or modify it
// under the terms of the GNU General Public License as published by the Free
// Software Foundation, either version 3 of the License, or (at your option)
// any later version. See the LICENSE file for details.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'src/app.dart';
import 'src/data/database.dart';
import 'src/data/repository.dart';
import 'src/letters/letter_library.dart';
import 'src/ratecon/document_reader.dart';
import 'src/ratecon/ratecon_template.dart';
import 'src/state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openBrokercutDatabase();
  final store = AppStore(
    repository: Repository(db),
    letters: await LetterLibrary.load(rootBundle),
    templates: await RateConTemplateSet.load(rootBundle),
    reader: DeviceDocumentReader(),
  );
  await store.reload();
  runApp(BrokercutApp(store: store));
}
