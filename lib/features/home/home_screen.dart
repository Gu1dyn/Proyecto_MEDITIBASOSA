import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../data/models/historial.dart';
import '../../data/repositories/historial_repository.dart';
import '../../data/repositories/tratamiento_repository.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import '../auth/pin_dialog.dart';
import '../reminder/reminder_screen.dart';

/// Pantalla 01 · Inicio: saludo, progreso del día y próxima toma.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _tratamientos = TratamientoRepository();
  final _historial = HistorialRepository();
  List<TomaProgramada> _tomas = [];
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    refrescoGlobal.addListener(_cargar);
    _reloj = Timer.periodic(const Duration(minutes: 1), (_) => _cargar());
    _cargar();
  }

  @override
  void dispose() {
    refrescoGlobal.removeListener(_cargar);
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    final tomas = await _tratamientos.tomasDelDia(DateTime.now());
    if (!mounted) return;
    setState(() => _tomas = tomas);
  }

  Future<void> _marcarTomada(TomaProgramada t) async {
    await _historial.registrar(t.recordatorio.id!, t.fechaProgramada, EstadoToma.tomada);
    notificarCambioDatos();
  }

  void _abrirToma(TomaProgramada t) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ReminderScreen(toma: t)));

  Future<void> _menu(String opcion) async {
    if (opcion == 'pin') {
      final ok = await crearPin(context);
      if (ok && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('PIN guardado.')));
      }
    } else {
      AuthService.instance.cerrarSesion();
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final nombre = AuthService.instance.adultoActual?.nombre ?? '';
    final tomadas = _tomas.where((t) => t.tomada).length;
    final pendientes = _tomas.where((t) => t.pendiente).toList();
    final proxima = pendientes.isEmpty ? null : pendientes.first;
    final despues = pendientes.skip(1).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              height: 64,
              width: 64,
              errorBuilder: (_, __, ___) => Container(
                height: 64,
                width: 64,
                decoration: const BoxDecoration(
                    color: AppColors.greenLight, shape: BoxShape.circle),
                child: const Icon(Icons.medication_rounded,
                    size: 32, color: AppColors.green),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(AppConstants.nombreApp,
                  style: TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      letterSpacing: 1)),
            ),
            PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'pin', child: Text('Crear o cambiar PIN')),
                PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text('${Formato.saludo(ahora)}, $nombre',
            style: Theme.of(context).textTheme.titleLarge),
        Text(Formato.fechaLarga(ahora), style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.tarjeta(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Expanded(
                    child: Text('Tu día, paso a paso',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Text('$tomadas de ${_tomas.length} tomas'),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: _tomas.isEmpty ? 0 : tomadas / _tomas.length,
                  backgroundColor: AppColors.greenLight,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (proxima != null)
          _tarjetaProxima(proxima, ahora)
        else
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.tarjeta(color: AppColors.greenLight),
            child: Text(
              _tomas.isEmpty
                  ? 'No tienes tomas programadas para hoy.'
                  : '¡Muy bien! Ya completaste tus tomas de hoy.',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
        if (despues.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Más tarde',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final t in despues)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: () => _abrirToma(t),
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border)),
                leading: const Icon(Icons.schedule, color: AppColors.green),
                title: Text(Formato.hora(t.fechaProgramada),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${t.nombre} ${t.concentracion}\n${t.tratamiento.cantidadPorToma}'),
                isThreeLine: true,
              ),
            ),
        ],
      ],
    );
  }

  Widget _tarjetaProxima(TomaProgramada t, DateTime ahora) {
    final esAhora = !t.fechaProgramada.isAfter(ahora.add(const Duration(minutes: 30)));
    return InkWell(
      onTap: () => _abrirToma(t),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: AppColors.green, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text('TU PRÓXIMA TOMA',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: AppColors.amber, borderRadius: BorderRadius.circular(8)),
                child: Text(esAhora ? 'Ahora' : 'Pronto',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 10),
            Text(Formato.hora(t.fechaProgramada),
                style: const TextStyle(
                    color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
            Text('${t.nombre} · ${t.concentracion}',
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            Text(t.tratamiento.resumenDosis,
                style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.white, foregroundColor: AppColors.green),
              onPressed: () => _marcarTomada(t),
              icon: const Icon(Icons.check_circle),
              label: const Text('Ya lo tomé',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text('Registro solo cuando lo hayas tomado.',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
