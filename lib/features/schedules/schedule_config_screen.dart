// features/schedules/schedule_config_screen.dart
// HU-04 · Pantalla 04 · Configurar/editar horario de toma
import 'package:flutter/material.dart';
import '../../data/models/medicamento.dart';
import '../../data/models/recordatorio.dart';
import '../../data/models/tratamiento.dart';
import '../../data/repositories/recordatorio_repository.dart';
import '../../data/repositories/tratamiento_repository.dart';
import '../../services/notification_service.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';

class ScheduleConfigScreen extends StatefulWidget {
  /// null = crear horario nuevo. Con datos = editar uno existente.
  final Recordatorio? recordatorio;

  /// Obligatorio en modo editar/añadir sobre un tratamiento ya guardado.
  final int? idTratamiento;

  /// Datos temporales del paso 1 cuando se crea un medicamento nuevo.
  final Medicamento? medicamento;
  final Tratamiento? tratamiento;

  const ScheduleConfigScreen({
    super.key,
    this.recordatorio,
    this.idTratamiento,
  })  : medicamento = null,
        tratamiento = null;

  /// Flujo paso 2 de 2 al agregar un medicamento nuevo.
  const ScheduleConfigScreen.nuevo({
    super.key,
    required Medicamento this.medicamento,
    required Tratamiento this.tratamiento,
  })  : recordatorio = null,
        idTratamiento = null;

  @override
  State<ScheduleConfigScreen> createState() => _ScheduleConfigScreenState();
}

class _ScheduleConfigScreenState extends State<ScheduleConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _recRepo = RecordatorioRepository();

  final Set<int> _diasSeleccionados = {};
  TimeOfDay _hora = const TimeOfDay(hour: 8, minute: 0);
  bool _notificar = true;
  bool _guardando = false;

  bool get _esMedicamentoNuevo =>
      widget.medicamento != null && widget.tratamiento != null;

  static const List<int> _diasOrden = [1, 2, 3, 4, 5, 6, 7];
  static const Map<int, String> _diaLargo = {
    1: 'Lun', 2: 'Mar', 3: 'Mié', 4: 'Jue',
    5: 'Vie', 6: 'Sáb', 7: 'Dom',
  };

  @override
  void initState() {
    super.initState();
    final r = widget.recordatorio;
    if (r != null) {
      _hora = TimeOfDay(hour: r.horas, minute: r.minutos);
      _notificar = r.notificar;
      _diasSeleccionados.addAll(r.diasSemana);
    }
  }

  Future<void> _pickHora() async {
    final t = await showTimePicker(context: context, initialTime: _hora);
    if (t != null) setState(() => _hora = t);
  }

  String get _horaStr =>
      '${_hora.hour.toString().padLeft(2, '0')}:'
      '${_hora.minute.toString().padLeft(2, '0')}';

  Future<void> _guardar() async {
    if (_guardando || !_formKey.currentState!.validate()) return;

    if (_diasSeleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos un día')),
      );
      return;
    }

    final diasStr = (_diasSeleccionados.toList()..sort()).join(',');

    setState(() => _guardando = true);
    try {
      if (_esMedicamentoNuevo) {
        final nuevoHorario = Recordatorio(
          idTratamiento: 0,
          hora: _horaStr,
          dias: diasStr,
          activo: true,
          notificar: _notificar,
        );
        await TratamientoRepository().crearCompleto(
          widget.medicamento!,
          widget.tratamiento!,
          [nuevoHorario],
        );
      } else {
        final idTrat = widget.recordatorio?.idTratamiento ?? widget.idTratamiento;
        if (idTrat == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: falta el medicamento al que pertenece el horario'),
              ),
            );
          }
          return;
        }

        final actuales = await _recRepo.porTratamiento(idTrat);

        final List<Recordatorio> nuevos;
        if (widget.recordatorio == null) {
          nuevos = [
            ...actuales,
            Recordatorio(
              idTratamiento: idTrat,
              hora: _horaStr,
              dias: diasStr,
              activo: true,
              notificar: _notificar,
            ),
          ];
        } else {
          nuevos = actuales.map((r) {
            if (r.id == widget.recordatorio!.id) {
              return Recordatorio(
                id: r.id,
                idTratamiento: idTrat,
                hora: _horaStr,
                dias: diasStr,
                activo: true,
                notificar: _notificar,
              );
            }
            return r;
          }).toList();
        }

        await _recRepo.reemplazar(idTrat, nuevos);
      }

      await NotificationService.instance.reprogramarTodo();
      notificarCambioDatos();

      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.recordatorio != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(esEdicion ? 'Editar horario' : 'Horario de toma'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_esMedicamentoNuevo) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.tarjeta(color: AppColors.greenLight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Paso 2 de 2 · Define el horario',
                      style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.medicamento!.nombreCompleto,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.tratamiento!.cantidadPorToma,
                      style: const TextStyle(color: AppColors.muted, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            const Text(
              'Días de la semana',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _diasOrden.map((d) {
                final sel = _diasSeleccionados.contains(d);
                return FilterChip(
                  label: Text(
                    _diaLargo[d]!,
                    style: const TextStyle(fontSize: 16),
                  ),
                  selected: sel,
                  onSelected: (v) {
                    setState(() {
                      v ? _diasSeleccionados.add(d)
                        : _diasSeleccionados.remove(d);
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(
                    () => _diasSeleccionados.addAll(_diasOrden),
                  ),
                  child: const Text('Todos los días'),
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _diasSeleccionados
                      ..clear()
                      ..addAll({1, 2, 3, 4, 5}),
                  ),
                  child: const Text('Lunes a viernes'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text(
              'Hora de la toma',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickHora,
              icon: const Icon(Icons.access_time, size: 28),
              label: Text(
                _horaStr,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
              ),
            ),
            const SizedBox(height: 24),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Avisar con alarma',
                  style: TextStyle(fontSize: 18)),
              subtitle: const Text('Sonará a la hora indicada',
                  style: TextStyle(fontSize: 15)),
              value: _notificar,
              onChanged: (v) => setState(() => _notificar = v),
            ),
            const SizedBox(height: 32),

            ElevatedButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save, size: 28),
              label: Text(
                esEdicion ? 'Guardar cambios' : 'Guardar horario',
                style: const TextStyle(fontSize: 20),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
          ],
        ),
      ),
    );
  }
}