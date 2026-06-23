import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'app_scaffold.dart';
import 'credential_preview_screen.dart';

class SearchStudentScreen extends StatefulWidget {
  const SearchStudentScreen({super.key});

  @override
  State<SearchStudentScreen> createState() => _SearchStudentScreenState();
}

class _SearchStudentScreenState extends State<SearchStudentScreen> {
  final supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  Map<String, dynamic>? student;

  Future<void> _searchStudent() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    final data = await supabase
        .from('students')
        .select()
        .ilike('name', '%$query%')
        .limit(1);

    if (data.isNotEmpty) {
      setState(() {
        student = Map<String, dynamic>.from(data.first);
      });
    } else {
      setState(() {
        student = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Alumno no encontrado")),
      );
    }
  }

  Future<Uint8List> _loadNetworkImage(String url) async {
    final response = await http.get(Uri.parse(url));
    return response.bodyBytes;
  }

  /// ✅ Exportar credencial horizontal con logo y nombre de escuela
  Future<void> _exportCredential(Map<String, dynamic> student) async {
    final pdf = pw.Document();

    final logoBytes = await _loadNetworkImage(
      'https://iqjlvnsjihrpyhhtvqlw.supabase.co/storage/v1/object/public/logos/logo.png',
    );
    final fotoBytes = student['foto_url'] != null && student['foto_url'].toString().isNotEmpty
        ? await _loadNetworkImage(student['foto_url'])
        : null;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape, // ✅ horizontal tipo tarjeta
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              width: 500,
              height: 250,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border.all(color: PdfColors.blue, width: 3),
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  // ✅ Encabezado con logo y nombre
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Image(pw.MemoryImage(logoBytes), height: 50),
                      pw.SizedBox(width: 10),
                      pw.Flexible(
                        child: pw.Text(
                          "Esc. Sec. No. 135 'Gilberto Bosques Saldívar'",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  // ✅ Cuerpo principal
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(
                        children: [
                          if (fotoBytes != null)
                            pw.Image(pw.MemoryImage(fotoBytes), height: 100, width: 100),
                          pw.SizedBox(height: 10),
                          pw.Text(student['name'],
                              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                          pw.Text("Grupo: ${student['group_name']}"),
                        ],
                      ),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: student['id'].toString(),
                        width: 120,
                        height: 120,
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    "Escanea este código para registrar asistencia",
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: "credencial_${student['name']}_${student['group_name']}.pdf",
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("✅ Credencial exportada para ${student['name']}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: "Buscar Alumno",
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: "Nombre del alumno",
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.person),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _searchStudent,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (student != null)
              Card(
                elevation: 8,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      student!['foto_url'] != null && student!['foto_url'].toString().isNotEmpty
                          ? CircleAvatar(
                              backgroundImage: NetworkImage(student!['foto_url']),
                              radius: 50,
                            )
                          : const CircleAvatar(radius: 50, child: Icon(Icons.person)),
                      const SizedBox(height: 10),
                      Text(student!['name'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text("Grupo: ${student!['group_name']}"),
                      const SizedBox(height: 20),
                      QrImageView(
                        data: student!['id'].toString(),
                        size: 120,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1976D2),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.visibility),
                              label: const Text("Ver credencial"),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CredentialPreviewScreen(student: student!),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1976D2),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.download),
                              label: const Text("Descargar PDF"),
                              onPressed: () => _exportCredential(student!),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
