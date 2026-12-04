import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:login2/service/service.dart';
import 'package:login2/core/app_colors.dart';

class RentalBillPage extends StatefulWidget {
  final String rentId;

  const RentalBillPage({
    super.key,
    required this.rentId,
  });

  @override
  State<RentalBillPage> createState() => _RentalBillPageState();
}

class _RentalBillPageState extends State<RentalBillPage> {
  String? pdfPath;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadPdf();
  }

  Future<void> loadPdf() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final pdfBytes = await HttpService.getRentalBillPdf(
        rentId: widget.rentId,
      );

      if (pdfBytes != null && pdfBytes.isNotEmpty) {
        await savePdf(pdfBytes);
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
            errorMessage = 'Unable to load rental bill.';
          });
        }
      }
    } catch (e) {
      debugPrint('Rental PDF Error: $e');

      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = 'Failed to load rental bill.';
        });
      }
    }
  }

  Future<void> savePdf(Uint8List bytes) async {
    final directory = await getTemporaryDirectory();

    final file = File(
      '${directory.path}/rental_bill_${widget.rentId}.pdf',
    );

    await file.writeAsBytes(bytes, flush: true);

    if (!mounted) return;

    setState(() {
      pdfPath = file.path;
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> sharePdf() async {
    if (pdfPath == null) return;

    try {
      await Share.shareXFiles(
        [XFile(pdfPath!)],
        subject: 'Rental Bill',
      );
    } catch (e) {
      debugPrint('Share PDF Error: $e');
    }
  }

  Future<void> printPdf() async {
    if (pdfPath == null) return;

    try {
      final file = File(pdfPath!);

      if (!await file.exists()) return;

      final bytes = await file.readAsBytes();

      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Rental Bill ${widget.rentId}',
      );
    } catch (e) {
      debugPrint('Print PDF Error: $e');
    }
  }

  Widget _emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.primary),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_outlined,
                size: 38,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Rental Bill Preview',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? 'PDF is not available.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: loadPdf,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: const Text(
          'Rental Bill',
          style: TextStyle(
            color: AppColors.textOnColor,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.appBarGradient,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
        actions: [
          IconButton(
            onPressed: pdfPath == null ? null : sharePdf,
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share PDF',
          ),
          IconButton(
            onPressed: pdfPath == null ? null : printPdf,
            icon: const Icon(Icons.print_outlined),
            tooltip: 'Print PDF',
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            )
          : pdfPath == null
              ? _emptyState()
              : Container(
                  color: AppColors.softGrey,
                  child: PDFView(
                    filePath: pdfPath!,
                    enableSwipe: true,
                    swipeHorizontal: false,
                    autoSpacing: true,
                    pageFling: true,
                    pageSnap: true,
                    onError: (error) {
                      debugPrint('PDF Error: $error');
                    },
                    onPageError: (page, error) {
                      debugPrint(
                        'PDF Page Error: $page - $error',
                      );
                    },
                  ),
                ),
    );
  }
}
