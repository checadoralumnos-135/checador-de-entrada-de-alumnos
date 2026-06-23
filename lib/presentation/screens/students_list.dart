import 'dart:io';
import 'dart:convert'; // 👈 necesario para utf8.decode
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_selector/file_selector.dart';
import 'package:csv/csv.dart';
import 'edit_student_screen.dart';

class StudentsListScreen extends StatefulWidget {
  const StudentsListScreen({super.key});

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final supabase = Supabase.instance.client;
  Map<String, List<Map<String, dynamic>>> groupedStudents = {};

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final data = await supabase.from('students').select();
    if (!mounted) return;

    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var student in data) {
      final group = student['group_name'] ?? 'Sin grupo';
      grouped.putIfAbsent(group, () => []);
      grouped[group]!.add(student);
    }

    setState(() {
      groupedStudents = grouped;
    });
  }

  Future<void> _deleteStudent(String id) async {
    try {
      await supabase.from('students').delete().eq('id', id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Alumno eliminado correctamente")),
        );
      }
      _loadStudents();
    } catch (e) {
      debugPrint('❌ Error al eliminar alumno: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al eliminar alumno")),
        );
      }
    }
  }

  Future<void> _deleteAllStudents() async {
    try {
      await supabase.from('students').delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Se eliminaron todos los alumnos")),
        );
      }
      _loadStudents();
    } catch (e) {
      debugPrint('❌ Error al eliminar todos los alumnos: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al eliminar todos los alumnos")),
        );
      }
    }
  }

  Future<void> _importCSV() async {
    try {
      final typeGroup = XTypeGroup(label: 'CSV', extensions: ['csv']);
      final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);

      if (file == null) return;

      final content = utf8.decode(await file.readAsBytes());
      final rows = const CsvToListConverter().convert(content);
      if (rows.isEmpty) return;

      final headers = rows.first.map((h) => h.toString().trim().toLowerCase()).toList();
      bool hasName = headers.any((h) => h.contains('name'));
      bool hasGroup = headers.any((h) => h.contains('group'));
      bool hasFotoUrl = headers.any((h) => h.contains('foto_url'));
      bool hasFotoFile = headers.any((h) => h.contains('foto_file'));

      if (!hasName || !hasGroup) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("❌ El archivo no tiene encabezados válidos")),
          );
        }
        return;
      }

      final existing = await supabase.from('students').select('name, group_name');
      final existingSet = existing
          .map((e) => "${e['name'].toString().trim().toLowerCase()}-${e['group_name'].toString().trim().toLowerCase()}")
          .toSet();

      int insertedCount = 0;

      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];
        final name = row[0].toString().trim();
        final group = row[1].toString().trim();
        final fotoUrl = hasFotoUrl && row.length > 2 ? row[2].toString().trim() : '';
        final fotoFile = hasFotoFile && row.length > 3 ? row[3].toString().trim() : '';

        final key = "${name.toLowerCase()}-${group.toLowerCase()}";
        if (existingSet.contains(key)) continue;

        await supabase.from('students').insert({
          'name': name,
          'group_name': group,
          'foto_url': fotoUrl,
          'foto_file': fotoFile,
        });

        existingSet.add(key);
        insertedCount++;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("✅ Se importaron $insertedCount alumnos")),
        );
      }

      _loadStudents();
    } catch (e) {
      debugPrint("❌ Error al importar CSV: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al importar archivo CSV")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lista de Alumnos"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            tooltip: "Eliminar todos",
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Confirmar"),
                  content: const Text("¿Eliminar TODOS los alumnos?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text("Cancelar"),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text("Eliminar"),
                    ),
                  ],
                ),
              );
              if (confirm == true) _deleteAllStudents();
            },
          ),
        ],
      ),
      body: groupedStudents.isEmpty
          ? const Center(child: Text("No hay alumnos registrados"))
          : ListView(
              children: groupedStudents.entries.map((entry) {
                final groupName = entry.key;
                final students = entry.value;

                return ExpansionTile(
                  title: Text("Grupo: $groupName"),
                  children: students.map((student) {
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.grey[300],
                        child: ClipOval(
                          child: (student['foto_url'] != null &&
                                  student['foto_url'].toString().trim().isNotEmpty)
                              ? Image.network(
                                  student['foto_url'].toString().trim(),
                                  fit: BoxFit.cover,
                                  width: 48,
                                  height: 48,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(Icons.person,
                                        size: 32, color: Colors.black54);
                                  },
                                )
                              : const Icon(Icons.person,
                                  size: 32, color: Colors.black54),
                        ),
                      ),
                      title: Text(student['name']),
                      subtitle: Text("ID: ${student['id']}"),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EditStudentScreen(student: student),
                                ),
                              ).then((_) {
                                _loadStudents();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text("✅ Alumno editado correctamente")),
                                  );
                                }
                              });
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () =>
                                _deleteStudent(student['id'].toString()),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              }).toList(),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _importCSV,
        child: const Icon(Icons.upload_file),
        tooltip: "Importar Excel/CSV",
      ),
    );
  }
}
