import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mon_app_crud/repositories/product_repository.dart';
import 'package:mon_app_crud/screens/form_screen.dart';

Widget buildTestApp() {
  return ChangeNotifierProvider(
    create: (_) => ProductRepository(),
    child: const MaterialApp(
      home: FormScreen(),
    ),
  );
}

void main() {
  testWidgets('Formulaire vide affiche les erreurs', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Le titre est obligatoire'), findsOneWidget);
    expect(find.text('La description est obligatoire'), findsOneWidget);
  });

  testWidgets('Titre trop court affiche une erreur', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithIcon(TextFormField, Icons.title),
      'ab',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Minimum 3 caracteres'), findsOneWidget);
  });
}