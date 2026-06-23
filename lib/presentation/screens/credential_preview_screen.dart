import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'app_scaffold.dart'; // ✅ Layout base con banner

class CredentialPreviewScreen extends StatelessWidget {
  final Map<String, dynamic> student;
  const CredentialPreviewScreen({super.key, required this.student});

  Future<Uint8List> _loadNetworkImage(String url) async {
    final response = await http.get(Uri.parse(url));
    return response.bodyBytes;
  }

  Future<void> _exportCredential(BuildContext context) async {
    final pdf = pw.Document();

    final logoBytes = await _loadNetworkImage(
      'https://yhjafazkervajysasfxe.supabase.co/storage/v1/object/public/logos/logo.png',
    );
    final fotoBytes = student['foto_url'] != null && student['foto_url'].toString().isNotEmpty
        ? await _loadNetworkImage(student['foto_url'])
        : null;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape, // ✅ formato horizontal tipo tarjeta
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
                  // ✅ Encabezado con logo y nombre de escuela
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
                  // ✅ Cuerpo principal tipo tarjeta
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
      title: "Vista previa de credencial",
      body: Center(
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ✅ Encabezado con logo y nombre de escuela
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/logo.png', height: 40),
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Text(
                        "Esc. Sec. Gral. No. 135 'Gilberto Bosques Saldívar'",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                        overflow: TextOverflow.ellipsis, // ✅ evita desbordamiento
                        maxLines: 1,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // ✅ Cuerpo principal tipo tarjeta
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        student['foto_url'] != null && student['foto_url'].toString().isNotEmpty
                            ? CircleAvatar(
                                backgroundImage: NetworkImage(student['foto_url']),
                                radius: 50,
                              )
                            : const CircleAvatar(radius: 50, child: Icon(Icons.person)),
                        const SizedBox(height: 10),
                        Text(student['name'],
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text("Grupo: ${student['group_name']}"),
                      ],
                    ),
                    QrImageView(
                      data: student['id'].toString(),
                      size: 120,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text("Escanea este código para registrar asistencia",
                    style: TextStyle(fontSize: 12)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white, // ✅ texto visible
                  ),
                  icon: const Icon(Icons.download),
                  label: const Text("Exportar a PDF"),
                  onPressed: () => _exportCredential(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
