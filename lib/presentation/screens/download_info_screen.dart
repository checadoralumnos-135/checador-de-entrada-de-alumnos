import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:open_filex/open_filex.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart'; // ✅ nuevo import

class DownloadInfoScreen extends StatefulWidget {
  const DownloadInfoScreen({super.key});

  @override
  State<DownloadInfoScreen> createState() => _DownloadInfoScreenState();
}

class _DownloadInfoScreenState extends State<DownloadInfoScreen> {
  final supabase = Supabase.instance.client;
  List<String> groups = [];
  List<Map<String, dynamic>> attendance = [];
  String? selectedGroup;
  String? selectedRange;

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    final data = await supabase
        .from('students')
        .select('group_name')
        .order('group_name', ascending: true);

    final uniqueGroups =
        data.map((row) => row['group_name'] as String).toSet().toList();

    if (!mounted) return;
    setState(() {
      groups = uniqueGroups;
    });
  }

  Future<void> _loadAttendance(String group) async {
    final studentsData = await supabase
        .from('students')
        .select('id, name, group_name')
        .eq('group_name', group);

    final now = DateTime.now();
    final limiteFalta = DateTime(now.year, now.month, now.day, 12, 30);

    final attendanceData = await supabase
        .from('attendance')
        .select('student_id, status, timestamp')
        .gte('timestamp', DateTime(now.year, now.month, now.day).toIso8601String());

    final Map<String, Map<String, dynamic>> asistenciaPorAlumno = {
      for (var a in attendanceData) a['student_id'] as String: a
    };

    final resultado = studentsData.map((s) {
      final registro = asistenciaPorAlumno[s['id']];
      String status;
      String? timestamp;

      if (registro != null) {
        status = registro['status'];
        timestamp = registro['timestamp'];
      } else {
        if (now.isAfter(limiteFalta)) {
          status = 'falta';
        } else {
          status = 'sin registro';
        }
        timestamp = null;
      }

      return {
        'students': s,
        'status': status,
        'timestamp': timestamp,
      };
    }).toList();

    if (!mounted) return;
    setState(() {
      selectedGroup = group;
      selectedRange = null;
      attendance = resultado;
    });
  }

  Future<void> _loadAttendanceByRange(String group, String range) async {
    final studentsData = await supabase
        .from('students')
        .select('id, name, group_name')
        .eq('group_name', group);

    final now = DateTime.now();
    final limiteFalta = DateTime(now.year, now.month, now.day, 12, 30);

    DateTime inicio;
    DateTime fin;

    if (range == 'hoy') {
      inicio = DateTime(now.year, now.month, now.day);
      fin = inicio.add(const Duration(days: 1));
    } else if (range == 'semana') {
      inicio = now.subtract(Duration(days: now.weekday - 1));
      fin = inicio.add(const Duration(days: 7));
    } else if (range == 'mes') {
      inicio = DateTime(now.year, now.month, 1);
      fin = DateTime(now.year, now.month + 1, 1);
    } else {
      inicio = DateTime(now.year, now.month, now.day);
      fin = inicio.add(const Duration(days: 1));
    }

    final attendanceData = await supabase
        .from('attendance')
        .select('student_id, status, timestamp')
        .gte('timestamp', inicio.toIso8601String())
        .lt('timestamp', fin.toIso8601String());

    final Map<String, Map<String, dynamic>> asistenciaPorAlumno = {
      for (var a in attendanceData) a['student_id'] as String: a
    };

    final resultado = studentsData.map((s) {
      final registro = asistenciaPorAlumno[s['id']];
      String status;
      String? timestamp;

      if (registro != null) {
        status = registro['status'];
        timestamp = registro['timestamp'];
      } else {
        if (now.isAfter(limiteFalta)) {
          status = 'falta';
        } else {
          status = 'sin registro';
        }
        timestamp = null;
      }

      return {
        'students': s,
        'status': status,
        'timestamp': timestamp,
      };
    }).toList();

    if (!mounted) return;
    setState(() {
      selectedGroup = group;
      selectedRange = range;
      attendance = resultado;
    });
  }

  Future<void> _exportPDF() async {
    await _exportCustomPDF(attendance, "Asistencia");
  }

  Future<void> _exportPDFfaltas() async {
    final faltas = attendance.where((a) => a['status'] == 'falta').toList();
    await _exportCustomPDF(faltas, "Faltas");
  }

  Future<void> _exportPDFretardos() async {
    final retardos = attendance.where((a) => a['status'] == 'retardo').toList();
    await _exportCustomPDF(retardos, "Retardos");
  }

  Future<void> _exportCustomPDF(List<Map<String, dynamic>> data, String tipo) async {
    if (data.isEmpty || selectedGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No hay datos de $tipo para exportar')),
      );
      return;
    }

    if (Platform.isAndroid) {
      if (await Permission.storage.isDenied) {
        await Permission.storage.request();
      }
    }

    final fontRegularData = await rootBundle.load("assets/fonts/Roboto-Regular.ttf");
    final ttfRegular = pw.Font.ttf(fontRegularData);
    final fontBoldData = await rootBundle.load("assets/fonts/Roboto-Bold.ttf");
    final ttfBold = pw.Font.ttf(fontBoldData);

    final pdf = pw.Document();
    final now = DateTime.now();
    final fechaActual = "${now.day}-${now.month}-${now.year}";

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Text('Reporte de $tipo', style: pw.TextStyle(font: ttfBold, fontSize: 24)),
              pw.SizedBox(height: 10),
              pw.Text('Grupo: $selectedGroup', style: pw.TextStyle(font: ttfRegular)),
              if (selectedRange != null)
                pw.Text('Filtro: $selectedRange', style: pw.TextStyle(font: ttfRegular)),
              pw.Text('Fecha: $fechaActual', style: pw.TextStyle(font: ttfRegular)),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headers: ['Nombre', 'Grupo', 'Estado', 'Fecha'],
                headerStyle: pw.TextStyle(font: ttfBold),
                cellStyle: pw.TextStyle(font: ttfRegular),
                data: data.map((item) {
                  final student = item['students'];
                  final timestamp = item['timestamp'];
                  String fechaFormateada = '';
                  if (timestamp != null && timestamp.toString().isNotEmpty) {
                    final fecha = DateTime.parse(timestamp);
                    fechaFormateada =
                        "${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year} ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}";
                  } else {
                    fechaFormateada =
                        "${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}";
                  }
                  return [
                    student?['name'] ?? '',
                    student?['group_name'] ?? '',
                    item['status'] ?? '',
                    fechaFormateada,
                  ];
                }).toList(),
              ),
            ],
          );
        },
      ),
    );

    // ✅ Guardar en carpeta Descargas
    final dir = await getDownloadsDirectory();
    final file = File('${dir!.path}/${tipo}_${selectedGroup}_${selectedRange ?? "hoy"}_$fechaActual.pdf');
    await file.writeAsBytes(await pdf.save());

    // ✅ Abrir archivo
    await OpenFilex.open(file.path);

    // ✅ Confirmación visual
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("✅ PDF de $tipo guardado en Descargas")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Descargar Información')),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: groups.map((g) {
              return ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onPressed: () => _loadAttendance(g),
                child: Text('Grupo $g'),
              );
            }).toList(),
          ),
          const Divider(),
          if (selectedGroup != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _loadAttendanceByRange(selectedGroup!, 'hoy'),
                  child: const Text('Hoy'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _loadAttendanceByRange(selectedGroup!, 'semana'),
                  child: const Text('Semana'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _loadAttendanceByRange(selectedGroup!, 'mes'),
                  child: const Text('Mes'),
                ),
              ],
            ),
            const Divider(),
          ],
          Expanded(
            child: attendance.isEmpty
                ? const Center(
                    child: Text(
                      'Sin datos',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: attendance.length,
                    itemBuilder: (context, index) {
                      final item = attendance[index];
                      final student = item['students'];

                      if (student == null) return const SizedBox.shrink();

                      final name = student['name'];
                      final groupName = student['group_name'];
                      final status = item['status'];
                      final timestamp = item['timestamp'];

                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          leading: const Icon(Icons.person, color: Colors.blue),
                          title: Text(
                            name,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          subtitle: Text(
                            'Grupo: $groupName\nEstado: $status\nFecha: ${timestamp ?? "-"}',
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // Botón Exportar PDF general
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: _exportPDF,
            child: const Text('Exportar PDF'),
          ),
          const SizedBox(height: 8),
          // Botón Ver Faltas
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final faltas = attendance.where((a) => a['status'] == 'falta').toList();
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("Faltas"),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: faltas.length,
                      itemBuilder: (context, index) {
                        final student = faltas[index]['students'];
                        return ListTile(
                          leading: const Icon(Icons.person, color: Colors.red),
                          title: Text(student['name']),
                          subtitle: Text("Grupo: ${student['group_name']}"),
                        );
                      },
                    ),
                  ),
                  actions: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _exportPDFfaltas,
                      child: const Text("Exportar PDF Faltas"),
                    ),
                  ],
                ),
              );
            },
            child: const Text("Ver Faltas"),
          ),
          const SizedBox(height: 8),
          // Botón Ver Retardos
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final retardos = attendance.where((a) => a['status'] == 'retardo').toList();
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("Retardos"),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: retardos.length,
                      itemBuilder: (context, index) {
                        final student = retardos[index]['students'];
                        return ListTile(
                          leading: const Icon(Icons.person, color: Colors.purple),
                          title: Text(student['name']),
                          subtitle: Text("Grupo: ${student['group_name']}"),
                        );
                      },
                    ),
                  ),
                  actions: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _exportPDFretardos,
                      child: const Text("Exportar PDF Retardos"),
                    ),
                  ],
                ),
              );
            },
            child: const Text("Ver Retardos"),
          ),
        ],
      ),
    );
  }
}
