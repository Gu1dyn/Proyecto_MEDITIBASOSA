import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../data/models/medicamento.dart';
import '../../data/models/tratamiento.dart';
import '../../services/auth_service.dart';
import '../schedules/schedule_config_screen.dart';

/// Pantalla 03 · Agregar medicamento — paso 1 de 2 (Figma 03).
///
/// Recoge los datos del medicamento y las indicaciones del tratamiento,
/// y los pasa al paso 2 ([ScheduleConfigScreen.nuevo]) sin guardar todavía.
class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _concentracionCtrl = TextEditingController();
  final _cantidadCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  String _presentacion = AppConstants.presentaciones.first;
  String _via = AppConstants.vias.first;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _concentracionCtrl.dispose();
    _cantidadCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  InputDecoration _decoracionCampo(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.green, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      );

  Future<void> _continuar() async {
    if (!_formKey.currentState!.validate()) return;

    final idAdulto = AuthService.instance.adultoActual?.id;
    if (idAdulto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay una sesión activa. Inicia sesión nuevamente.'),
        ),
      );
      return;
    }

    final concentracion = _concentracionCtrl.text.trim();
    final notas = _notasCtrl.text.trim();

    final medicamento = Medicamento(
      nombre: _nombreCtrl.text.trim(),
      concentracion: concentracion.isEmpty ? null : concentracion,
      presentacion: _presentacion,
      viaAdministracion: _via,
    );

    final tratamiento = Tratamiento(
      idAdulto: idAdulto,
      idMedicamento: 0,
      cantidadPorToma: _cantidadCtrl.text.trim(),
      fechaInicio: DateTime.now(),
      notas: notas.isEmpty ? null : notas,
    );

    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleConfigScreen.nuevo(
          medicamento: medicamento,
          tratamiento: tratamiento,
        ),
      ),
    );

    if (guardado == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.green,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 8),
                              minimumSize: const Size(0, 48),
                            ),
                            icon: const Icon(Icons.arrow_back, size: 22),
                            label: const Text(
                              'Volver',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'PASO 1 DE 2',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nuevo medicamento',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.green,
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Primero, los datos de tu medicamento',
                        style: TextStyle(color: AppColors.muted, fontSize: 16),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.greenLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Copia los datos de tu fórmula médica. No cambies la dosis indicada.',
                          style: TextStyle(fontSize: 16, height: 1.35),
                        ),
                      ),
                      const SizedBox(height: 20),

                      _etiqueta('Nombre del medicamento'),
                      TextFormField(
                        controller: _nombreCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(fontSize: 18),
                        decoration: _decoracionCampo('Ej.: Losartán'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Escribe el nombre del medicamento.'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _etiqueta('Concentración'),
                                TextFormField(
                                  controller: _concentracionCtrl,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(fontSize: 18),
                                  decoration: _decoracionCampo('Ej.: 50 mg'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _etiqueta('Presentación'),
                                DropdownButtonFormField<String>(
                                  initialValue: _presentacion,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: AppColors.green,
                                  ),
                                  style: const TextStyle(
                                      fontSize: 18, color: Colors.black87),
                                  decoration: _decoracionCampo(''),
                                  items: AppConstants.presentaciones
                                      .map((p) => DropdownMenuItem(
                                            value: p,
                                            child: Text(p),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _presentacion = v);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _etiqueta('Cantidad por toma'),
                      TextFormField(
                        controller: _cantidadCtrl,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(fontSize: 18),
                        decoration: _decoracionCampo('Ej.: 1 tableta'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Indica la cantidad por toma.'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      _etiqueta('Vía de administración'),
                      DropdownButtonFormField<String>(
                        initialValue: _via,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.green,
                        ),
                        style: const TextStyle(
                            fontSize: 18, color: Colors.black87),
                        decoration: _decoracionCampo(''),
                        items: AppConstants.vias
                            .map((via) => DropdownMenuItem(
                                  value: via,
                                  child: Text(via),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _via = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      _etiqueta('Notas (opcional)'),
                      TextFormField(
                        controller: _notasCtrl,
                        maxLines: 2,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 18),
                        decoration: _decoracionCampo(
                          'Ej.: indicaciones de tu fórmula',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  onPressed: _continuar,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text(
                    'Continuar al horario',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          texto,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      );
}
