import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_scaffold.dart'; // ✅ Layout base con banner

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final supabase = Supabase.instance.client;
  String? lastScannedId;
  DateTime? lastScanTime;
  bool isProcessing = false;

  /// ✅ Cargar configuración desde Supabase
  Future<Map<String, dynamic>> _loadSettings() async {
    final data = await supabase.from('settings').select().eq('id', 1).maybeSingle();
    return data ?? {
      'entry_time': '07:00',
      'tolerance': 35,
      'absence_limit': '12:30', // 👈 nuevo campo para falta
    };
  }

  /// ✅ Calcular status usando configuración
  String _calculateStatus(DateTime now, Map<String, dynamic> settings) {
    final localNow = now.toLocal();

    // Hora de entrada
    final parts = settings['entry_time'].split(':');
    final apertura = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    // Tolerancia
    final tolerancia = apertura.add(Duration(minutes: settings['tolerance']));

    // Límite de falta
    final faltaParts = settings['absence_limit'].split(':');
    final limiteFalta = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      int.parse(faltaParts[0]),
      int.parse(faltaParts[1]),
    );

    if (localNow.isBefore(apertura)) {
      return "presente";
    } else if (localNow.isBefore(tolerancia)) {
      return "presente";
    } else if (localNow.isBefore(limiteFalta)) {
      return "retardo";
    } else {
      return "falta";
    }
  }

  /// Guardar asistencia validando alumno y evitando duplicados
  Future<void> _saveAttendance(String studentId) async {
    final now = DateTime.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);

    try {
      final student = await supabase
          .from('students')
          .select('id')
          .eq('id', studentId)
          .maybeSingle();

      if (student == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 8),
                Text('QR no corresponde a ningún alumno'),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }

      final existing = await supabase
          .from('attendance')
          .select()
          .eq('student_id', studentId)
          .gte('timestamp', today.toIso8601String());

      if (existing.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.warning, color: Colors.white),
                SizedBox(width: 8),
                Text('Ya se registró asistencia hoy'),
              ],
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }

      // ✅ Usar configuración para calcular status
      final settings = await _loadSettings();
      final status = _calculateStatus(now, settings);

      await supabase.from('attendance').insert({
        'student_id': studentId,
        'status': status,
        'timestamp': now.toIso8601String(),
      });

      if (!mounted) return;
      setState(() {
        lastScannedId = studentId;
        lastScanTime = now;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Text('Asistencia guardada: $status'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Text('Error al guardar asistencia: $e'),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: "Escanear QR automático",
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              onDetect: (capture) async {
                if (isProcessing) return;
                isProcessing = true;

                final barcode = capture.barcodes.first;
                final studentId = barcode.rawValue;

                if (studentId != null) {
                  await _saveAttendance(studentId);
                }

                await Future.delayed(const Duration(seconds: 3));
                isProcessing = false;
              },
            ),
          ),
          if (lastScannedId != null) ...[
            const SizedBox(height: 10),
            Text('Último alumno escaneado: $lastScannedId'),
          ],
        ],
      ),
    );
  }
}
