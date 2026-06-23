import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'app_scaffold.dart'; // ✅ Layout base con banner

class EditStudentScreen extends StatefulWidget {
  final Map<String, dynamic> student;
  const EditStudentScreen({super.key, required this.student});

  @override
  State<EditStudentScreen> createState() => _EditStudentScreenState();
}

class _EditStudentScreenState extends State<EditStudentScreen> {
  final supabase = Supabase.instance.client;
  late TextEditingController nameController;
  late TextEditingController groupController;
  String? fotoUrl;
  String? fotoFile;
  bool _isUploading = false; // indicador de carga

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.student['name']);
    groupController = TextEditingController(text: widget.student['group_name']);
    fotoUrl = widget.student['foto_url'];
    fotoFile = widget.student['foto_file'];
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile == null) return;

    final fileBytes = await pickedFile.readAsBytes();
    final fileName = "student_${widget.student['id']}_${DateTime.now().millisecondsSinceEpoch}.jpg";

    setState(() => _isUploading = true);

    try {
      if (fotoFile != null && fotoFile!.isNotEmpty) {
        await supabase.storage.from('students').remove([fotoFile!]);
      }

      await supabase.storage.from('students').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );

      final publicUrl = supabase.storage.from('students').getPublicUrl(fileName);

      await supabase.from('students').update({
        'foto_url': publicUrl,
        'foto_file': fileName,
      }).eq('id', widget.student['id']);

      if (!mounted) return;
      setState(() {
        fotoUrl = publicUrl;
        fotoFile = fileName;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Foto subida y guardada correctamente")),
      );

      debugPrint("✅ Foto subida: $publicUrl");
    } catch (e) {
      debugPrint("❌ Error al subir foto: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error al subir foto")),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _updateStudent() async {
    try {
      final response = await supabase
          .from('students')
          .update({
            'name': nameController.text,
            'group_name': groupController.text,
            'foto_url': fotoUrl ?? '',
            'foto_file': fotoFile ?? '',
          })
          .eq('id', widget.student['id'])
          .select();

      debugPrint('✅ Alumno actualizado: $response');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Cambios guardados correctamente")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('❌ Error al actualizar alumno: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al actualizar alumno")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: "Editar Alumno",
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Nombre"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: groupController,
              decoration: const InputDecoration(labelText: "Grupo"),
            ),
            const SizedBox(height: 20),

            // ✅ Título "Agregar foto"
            const Text(
              "Agregar foto",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
            ),
            const SizedBox(height: 10),

            // ✅ Vista previa de la foto
            if (fotoUrl != null && fotoUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(fotoUrl!, height: 120),
              ),
            const SizedBox(height: 20),

            // ✅ Indicador de carga
            if (_isUploading)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(),
              ),

            // ✅ Botones Galería y Cámara
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.photo),
                    label: const Text("Galería"),
                    onPressed: () => _pickImage(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Cámara"),
                    onPressed: () => _pickImage(ImageSource.camera),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 40),
              ),
              onPressed: _updateStudent,
              child: const Text("Guardar cambios"),
            ),
          ],
        ),
      ),
    );
  }
}
