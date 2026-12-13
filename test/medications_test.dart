import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:meditibasosa/core/app_theme.dart';
import 'package:meditibasosa/data/models/medicamento.dart';
import 'package:meditibasosa/data/models/recordatorio.dart';
import 'package:meditibasosa/data/models/tratamiento.dart';
import 'package:meditibasosa/features/medications/medications_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  Widget envolver(Widget child) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      );

  group('resumenHoras y resumenFrecuencia', () {
    test('resume 0, 1 y 2 horarios ordenados', () {
      expect(resumenHoras([]), 'Sin horario asignado');
      expect(resumenFrecuencia([]), 'Sin días configurados');

      const r1 = Recordatorio(
        id: 1,
        idTratamiento: 1,
        hora: '08:00',
        dias: '1,2,3,4,5,6,7',
      );
      expect(resumenFrecuencia([r1]), 'Una vez al día · todos los días');
      expect(resumenHoras([r1]), contains('8:00'));

      const r2 = Recordatorio(
        id: 2,
        idTratamiento: 1,
        hora: '20:00',
        dias: '1,2,3,4,5,6,7',
      );
      const r3 = Recordatorio(
        id: 3,
        idTratamiento: 1,
        hora: '07:30',
        dias: '1,2,3,4,5,6,7',
      );
      expect(resumenFrecuencia([r2, r3]), 'Dos veces al día · todos los días');
      expect(resumenHoras([r2, r3]), matches(r'^7:30.*y 8:00'));
    });

    test('respeta días específicos y horarios heterogéneos', () {
      const rLunMie = Recordatorio(
        id: 1,
        idTratamiento: 1,
        hora: '09:00',
        dias: '1,3',
      );
      const rVie = Recordatorio(
        id: 2,
        idTratamiento: 1,
        hora: '18:00',
        dias: '5',
      );
      expect(resumenFrecuencia([rLunMie]), 'Una vez al día · Lun, Mié');
      expect(resumenFrecuencia([rLunMie, rVie]),
          'Dos veces al día · según horario');
    });
  });

  group('MedicationsScreen', () {
    testWidgets('muestra estado vacío cuando no hay medicamentos',
        (tester) async {
      await tester.pumpWidget(
        envolver(MedicationsScreen(cargarDatos: () async => [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mis medicamentos'), findsOneWidget);
      expect(find.text('0 medicamentos en tu lista'), findsOneWidget);
      expect(find.text('Aún no tienes medicamentos en tu lista.'),
          findsOneWidget);
      expect(find.text('Tu información, a mano'), findsOneWidget);
    });

    testWidgets('muestra lista y abre detalle con acciones al tocar tarjeta',
        (tester) async {
      final items = <MedicamentoItem>[
        (
          tratamiento: Tratamiento(
            id: 1,
            idAdulto: 1,
            idMedicamento: 1,
            cantidadPorToma: '1 tableta',
            fechaInicio: DateTime(2026, 12, 1),
            notas: 'Tomar en ayunas',
            medicamento: const Medicamento(
              id: 1,
              nombre: 'Losartán',
              concentracion: '50 mg',
              presentacion: 'Tableta',
              viaAdministracion: 'Oral',
            ),
          ),
          recordatorios: const [
            Recordatorio(
              id: 10,
              idTratamiento: 1,
              hora: '08:00',
              dias: '1,2,3,4,5,6,7',
            ),
          ],
        ),
        (
          tratamiento: Tratamiento(
            id: 2,
            idAdulto: 1,
            idMedicamento: 2,
            cantidadPorToma: '1 tableta',
            fechaInicio: DateTime(2026, 12, 1),
            medicamento: const Medicamento(
              id: 2,
              nombre: 'Metformina',
              concentracion: '500 mg',
              presentacion: 'Tableta',
              viaAdministracion: 'Oral',
            ),
          ),
          recordatorios: const [
            Recordatorio(
              id: 11,
              idTratamiento: 2,
              hora: '07:30',
              dias: '1,2,3,4,5,6,7',
            ),
            Recordatorio(
              id: 12,
              idTratamiento: 2,
              hora: '20:00',
              dias: '1,2,3,4,5,6,7',
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        envolver(MedicationsScreen(cargarDatos: () async => items)),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 medicamentos en tu lista'), findsOneWidget);
      expect(find.text('Losartán'), findsOneWidget);
      expect(find.text('50 mg · 1 tableta'), findsOneWidget);
      expect(find.text('Una vez al día · todos los días'), findsOneWidget);
      expect(find.text('Metformina'), findsOneWidget);
      expect(find.text('Dos veces al día · todos los días'), findsOneWidget);

      await tester.tap(find.text('Losartán'));
      await tester.pumpAndSettle();

      expect(find.text('Losartán · 50 mg'), findsOneWidget);
      expect(find.text('Notas: Tomar en ayunas'), findsOneWidget);
      expect(find.text('Cambiar horario'), findsOneWidget);
      expect(find.text('Eliminar medicamento'), findsOneWidget);
    });
  });
}
