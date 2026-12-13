import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditibasosa/core/app_theme.dart';
import 'package:meditibasosa/data/models/adulto_mayor.dart';
import 'package:meditibasosa/features/medications/add_medication_screen.dart';
import 'package:meditibasosa/features/schedules/schedule_config_screen.dart';
import 'package:meditibasosa/services/auth_service.dart';

void main() {
  tearDown(() {
    AuthService.instance.adultoActual = null;
  });

  Widget envolver(Widget child) => MaterialApp(
        theme: AppTheme.light,
        home: child,
      );

  testWidgets('valida campos obligatorios antes de continuar al paso 2',
      (tester) async {
    AuthService.instance.adultoActual =
        const AdultoMayor(id: 1, idUsuario: 1, nombre: 'María');

    await tester.pumpWidget(envolver(const AddMedicationScreen()));

    await tester.ensureVisible(find.text('Continuar al horario'));
    await tester.tap(find.text('Continuar al horario'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe el nombre del medicamento.'), findsOneWidget);
    expect(find.text('Indica la cantidad por toma.'), findsOneWidget);
    expect(find.byType(ScheduleConfigScreen), findsNothing);
  });

  testWidgets('navega a ScheduleConfigScreen.nuevo con datos válidos',
      (tester) async {
    AuthService.instance.adultoActual =
        const AdultoMayor(id: 1, idUsuario: 1, nombre: 'María');

    await tester.pumpWidget(envolver(const AddMedicationScreen()));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Ej.: Losartán'), 'Losartán');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Ej.: 50 mg'), '50 mg');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Ej.: 1 tableta'), '1 tableta');

    await tester.ensureVisible(find.text('Continuar al horario'));
    await tester.tap(find.text('Continuar al horario'));
    await tester.pumpAndSettle();

    expect(find.byType(ScheduleConfigScreen), findsOneWidget);
    expect(find.text('Paso 2 de 2 · Define el horario'), findsOneWidget);
    expect(find.text('Losartán · 50 mg'), findsOneWidget);
    expect(find.text('1 tableta'), findsOneWidget);
  });
}
