import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:fidelidapp/core/utils/url_utils.dart';

class PdfViewerScreen extends StatelessWidget {

  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.url,
  });
  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    final directUrl = UrlUtils.convertToDirectDownloadLink(url);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              // Share implementation later
            },
          ),
        ],
      ),
      body: SfPdfViewer.network(
        directUrl,
        onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al cargar el PDF: ${details.description}')),
          );
        },
      ),
    );
  }
}
