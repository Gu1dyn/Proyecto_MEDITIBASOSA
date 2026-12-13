import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../data/models/recordatorio.dart';
import '../../data/models/tratamiento.dart';
import '../../data/repositories/recordatorio_repository.dart';
import '../../data/repositories/tratamiento_repository.dart';
import '../../services/notification_service.dart';
import '../auth/pin_dialog.dart';
import '../schedules/schedule_config_screen.dart';
import 'add_medication_screen.dart';

typedef MedicamentoItem = ({
  Tratamiento tratamiento,
  List<Recordatorio> recordatorios,
});

typedef CargadorMedicamentos = Future<List<MedicamentoItem>> Function();

/// Pantalla 02 · Mis medicamentos (Figma 02).
class MedicationsScreen extends StatefulWidget {
  /// Permite inyectar datos en pruebas sin depender de SQLite.
  final CargadorMedicamentos? cargarDatos;

  const MedicationsScreen({super.key, this.cargarDatos});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  final _tratamientos = TratamientoRepository();
  final _recordatorios = RecordatorioRepository();

  List<MedicamentoItem> _items = [];
  bool _cargando = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    refrescoGlobal.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    refrescoGlobal.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final List<MedicamentoItem> lista;
      if (widget.cargarDatos != null) {
        lista = await widget.cargarDatos!();
      } else {
        final tratamientos = await _tratamientos.listarConMedicamento();
        final todosRecs = await _recordatorios.listar();
        final porTratamiento = <int, List<Recordatorio>>{};
        for (final r in todosRecs) {
          if (!r.activo) continue;
          porTratamiento.putIfAbsent(r.idTratamiento, () => []).add(r);
        }
        lista = tratamientos.map((t) {
          final recs = [...(porTratamiento[t.id] ?? <Recordatorio>[])]
            ..sort((a, b) => a.hora.compareTo(b.hora));
          return (tratamiento: t, recordatorios: recs);
        }).toList();
      }
      if (!mounted) return;
      setState(() {
        _items = lista;
        _cargando = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = true;
      });
    }
  }

  Future<void> _abrirAgregar() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddMedicationScreen()),
    );
    if (guardado == true) _cargar();
  }

  Future<void> _cambiarHorario(MedicamentoItem item) async {
    final t = item.tratamiento;
    final nombre = t.medicamento?.nombre ?? 'este medicamento';
    final ok = await pedirPin(
      context,
      motivo: 'Escribe tu PIN para cambiar el horario de $nombre.',
    );
    if (!ok || !mounted || t.id == null) return;

    Recordatorio? seleccionado;
    bool continuar = true;

    if (item.recordatorios.length == 1) {
      seleccionado = item.recordatorios.first;
    } else if (item.recordatorios.length > 1) {
      final eleccion = await showDialog<({bool cancelar, Recordatorio? rec})>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('¿Qué horario deseas cambiar?'),
          children: [
            for (final r in item.recordatorios)
              SimpleDialogOption(
                onPressed: () =>
                    Navigator.pop(ctx, (cancelar: false, rec: r)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    '${Formato.horaTexto(r.hora)} · ${r.diasTexto}',
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ),
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.pop(ctx, (cancelar: false, rec: null)),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '+ Añadir otro horario',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.green,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      if (eleccion == null || eleccion.cancelar) {
        continuar = false;
      } else {
        seleccionado = eleccion.rec;
      }
    }

    if (!continuar || !mounted) return;

    final actualizado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleConfigScreen(
          recordatorio: seleccionado,
          idTratamiento: t.id!,
        ),
      ),
    );
    if (actualizado == true) _cargar();
  }

  Future<void> _eliminar(MedicamentoItem item) async {
    final t = item.tratamiento;
    final nombre = t.medicamento?.nombre ?? 'este medicamento';
    final pinValido = await pedirPin(
      context,
      motivo: 'Escribe tu PIN para eliminar $nombre.',
    );
    if (!pinValido || !mounted || t.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar $nombre?'),
        content: const Text(
          'Se borrará el medicamento junto con sus horarios e historial de tomas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(110, 48),
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    await _tratamientos.eliminarTratamiento(t.id!);
    await NotificationService.instance.reprogramarTodo();
    notificarCambioDatos();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$nombre eliminado de tu lista.')),
    );
  }

  void _mostrarDetalle(MedicamentoItem item) {
    final t = item.tratamiento;
    final med = t.medicamento;
    final notas = t.notas?.trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                med?.nombreCompleto ?? 'Medicamento',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: AppColors.green),
              ),
              const SizedBox(height: 6),
              Text(
                t.resumenDosis,
                style: const TextStyle(fontSize: 17, color: AppColors.muted),
              ),
              if (med?.presentacion != null &&
                  med!.presentacion!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Presentación: ${med.presentacion}',
                  style: const TextStyle(fontSize: 16, color: AppColors.muted),
                ),
              ],
              if (notas != null && notas.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.tarjeta(color: AppColors.bg),
                  child: Text(
                    'Notas: $notas',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Horarios configurados',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (item.recordatorios.isEmpty)
                const Text(
                  'Sin horarios activos.',
                  style: TextStyle(fontSize: 16, color: AppColors.muted),
                )
              else
                for (final r in item.recordatorios)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.schedule,
                            size: 18, color: AppColors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${Formato.horaTexto(r.hora)} · ${r.diasTexto}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _cambiarHorario(item);
                },
                icon: const Icon(Icons.schedule),
                label: const Text(
                  'Cambiar horario',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                ),
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _eliminar(item);
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text(
                  'Eliminar medicamento',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cantidad = _items.length;
    final textoConteo = cantidad == 1
        ? '1 medicamento en tu lista'
        : '$cantidad medicamentos en tu lista';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          AppConstants.nombreApp,
          style: TextStyle(
            color: AppColors.green,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Mis medicamentos',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: AppColors.green),
        ),
        const SizedBox(height: 4),
        Text(
          textoConteo,
          style: const TextStyle(color: AppColors.muted, fontSize: 16),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: _abrirAgregar,
          icon: const Icon(Icons.add),
          label: const Text(
            'Agregar medicamento',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        if (_cargando)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.tarjeta(),
            child: Column(
              children: [
                const Text(
                  'No pudimos cargar tus medicamentos.',
                  style: TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _cargar,
                  child: const Text('Reintentar', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          )
        else if (_items.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.tarjeta(),
            child: const Column(
              children: [
                Icon(Icons.medication_outlined,
                    size: 44, color: AppColors.green),
                SizedBox(height: 10),
                Text(
                  'Aún no tienes medicamentos en tu lista.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6),
                Text(
                  'Pulsa "Agregar medicamento" para registrar el primero.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: AppColors.muted),
                ),
              ],
            ),
          )
        else
          for (final item in _items)
            _TarjetaMedicamento(
              item: item,
              onTap: () => _mostrarDetalle(item),
            ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.greenLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tu información, a mano',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 4),
              Text(
                'Consulta cada medicamento para ver sus datos y cambiar sus horarios.',
                style: TextStyle(fontSize: 15, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TarjetaMedicamento extends StatelessWidget {
  final MedicamentoItem item;
  final VoidCallback onTap;

  const _TarjetaMedicamento({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = item.tratamiento;
    final med = t.medicamento;
    final conc = med?.concentracion;
    final detalleDosis = (conc != null && conc.isNotEmpty)
        ? '$conc · ${t.cantidadPorToma}'
        : t.cantidadPorToma;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.tarjeta(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.greenLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.medication_outlined,
                        color: AppColors.green,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            med?.nombre ?? 'Medicamento',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF173B31),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detalleDosis,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.schedule,
                        size: 18, color: AppColors.green),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        resumenHoras(item.recordatorios),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  resumenFrecuencia(item.recordatorios),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Formatea las horas activas de un medicamento, ej.: '7:30 a. m. y 8:00 p. m.'.
String resumenHoras(List<Recordatorio> recordatorios) {
  if (recordatorios.isEmpty) return 'Sin horario asignado';
  final ordenados = [...recordatorios]
    ..sort((a, b) => a.hora.compareTo(b.hora));
  final horas = ordenados.map((r) => Formato.horaTexto(r.hora)).toList();
  if (horas.length == 1) return horas.first;
  if (horas.length == 2) return '${horas[0]} y ${horas[1]}';
  return '${horas.sublist(0, horas.length - 1).join(', ')} y ${horas.last}';
}

/// Resume frecuencia y días de toma, ej.: 'Dos veces al día · todos los días'.
String resumenFrecuencia(List<Recordatorio> recordatorios) {
  if (recordatorios.isEmpty) return 'Sin días configurados';
  final n = recordatorios.length;
  final frecuencia = switch (n) {
    1 => 'Una vez al día',
    2 => 'Dos veces al día',
    3 => 'Tres veces al día',
    _ => '$n veces al día',
  };
  final textosDias = recordatorios.map((r) => r.diasTexto).toSet();
  final String dias;
  if (textosDias.length == 1) {
    final unico = textosDias.first;
    dias = (unico == 'Todos los días' || unico == 'Lunes a viernes')
        ? unico.toLowerCase()
        : unico;
  } else {
    dias = 'según horario';
  }
  return '$frecuencia · $dias';
}
