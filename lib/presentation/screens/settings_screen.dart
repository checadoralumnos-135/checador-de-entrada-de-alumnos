import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final supabase = Supabase.instance.client;

  final entryTimeController = TextEditingController();
  final toleranceController = TextEditingController();
  final absenceLimitController = TextEditingController();
  final passwordController = TextEditingController();

  Map<String, dynamic>? currentSettings;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final data = await supabase.from('settings').select().eq('id', 1).maybeSingle();
    if (data != null) {
      setState(() {
        currentSettings = data;
      });
      entryTimeController.text = data['entry_time'] ?? '07:00';
      toleranceController.text = data['tolerance']?.toString() ?? '35';
      absenceLimitController.text = data['absence_limit'] ?? '12:30';
    }
  }

  Future<void> _saveSettings() async {
    // ✅ Verificar contraseña antes de guardar
    if (passwordController.text != "admin123") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contraseña incorrecta'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    await supabase.from('settings').upsert({
      'id': 1,
      'entry_time': entryTimeController.text,
      'tolerance': int.tryParse(toleranceController.text) ?? 35,
      'absence_limit': absenceLimitController.text,
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Configuración guardada correctamente'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    _loadSettings(); // refrescar vista
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true, // 👈 evita overflow con teclado
      appBar: AppBar(title: const Text("Configuración de asistencia")),
      body: SingleChildScrollView( // 👈 permite scroll si el teclado tapa contenido
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ✅ Mostrar configuración actual
            if (currentSettings != null) Card(
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text("Configuración actual:", style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text("Entrada: ${currentSettings!['entry_time']}"),
                    Text("Tolerancia: ${currentSettings!['tolerance']} min"),
                    Text("Falta después de: ${currentSettings!['absence_limit']}"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            TextFormField(
              controller: entryTimeController,
              decoration: const InputDecoration(
                labelText: 'Hora de entrada (HH:MM)',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: toleranceController,
              decoration: const InputDecoration(
                labelText: 'Tolerancia en minutos',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: absenceLimitController,
              decoration: const InputDecoration(
                labelText: 'Hora límite de falta (HH:MM)',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: passwordController,
              decoration: const InputDecoration(
                labelText: 'Contraseña de administrador',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 40),
              ),
              onPressed: _saveSettings,
              child: const Text("Guardar"),
            ),
          ],
        ),
      ),
    );
  }
}
