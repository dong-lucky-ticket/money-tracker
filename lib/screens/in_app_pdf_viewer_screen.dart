import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../theme/app_colors.dart';

class InAppPdfViewerScreen extends StatefulWidget {
  final String title;
  final String url;

  const InAppPdfViewerScreen({
    super.key,
    required this.title,
    required this.url,
  });

  @override
  State<InAppPdfViewerScreen> createState() => _InAppPdfViewerScreenState();
}

class _InAppPdfViewerScreenState extends State<InAppPdfViewerScreen> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 Chrome/120.0 Mobile Safari/537.36',
      },
    ),
  );

  PdfDocument? _document;
  PdfControllerPinch? _controller;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await _dio.get<List<int>>(
        widget.url,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const FormatException('Empty PDF response');
      }

      final document = await PdfDocument.openData(Uint8List.fromList(bytes));
      if (!mounted) {
        await document.close();
        return;
      }

      final previousController = _controller;
      final previousDocument = _document;
      setState(() {
        _document = document;
        _controller = PdfControllerPinch(document: Future.value(document));
        _loading = false;
      });
      previousController?.dispose();
      await previousDocument?.close();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    final document = _document;
    if (document != null) unawaited(document.close());
    _dio.close(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || controller == null
              ? _LoadError(onRetry: _loadPdf)
              : Column(
                  children: [
                    Expanded(
                      child: PdfViewPinch(
                        controller: controller,
                        onDocumentError: (error) {
                          if (mounted) setState(() => _error = error);
                        },
                        backgroundDecoration: const BoxDecoration(
                          color: AppColors.pageBackground,
                        ),
                        padding: 12,
                      ),
                    ),
                    _PageControls(controller: controller),
                  ],
                ),
    );
  }
}

class _PageControls extends StatelessWidget {
  final PdfControllerPinch controller;

  const _PageControls({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 52,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ValueListenableBuilder<int>(
          valueListenable: controller.pageListenable,
          builder: (context, page, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: '上一页',
                onPressed: page > 1
                    ? () => controller.previousPage(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                        )
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text('$page / ${controller.pagesCount ?? page}'),
              IconButton(
                tooltip: '下一页',
                onPressed: page < (controller.pagesCount ?? page)
                    ? () => controller.nextPage(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                        )
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.picture_as_pdf_outlined,
                size: 40, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            const Text(
              'PDF 加载失败，请检查网络或公告链接。',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
