import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nb_utils/nb_utils.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../main.dart';
import '../utils/colors.dart';

class FedaPayWebViewScreen extends StatefulWidget {
  final String paymentUrl;
  final int trxId;
  final String baseUrl;
  final String apiKey;
  final String callbackUrl;

  const FedaPayWebViewScreen({
    super.key,
    required this.paymentUrl,
    required this.trxId,
    required this.baseUrl,
    required this.apiKey,
    this.callbackUrl = '',
  });

  @override
  State<FedaPayWebViewScreen> createState() => _FedaPayWebViewScreenState();
}

class _FedaPayWebViewScreenState extends State<FedaPayWebViewScreen> {
  late final WebViewController _controller;
  Timer? _pollTimer;
  double _progress = 0.0;
  bool _isChecking = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (mounted) {
              setState(() {
                _progress = progress / 100.0;
              });
            }
          },
          onPageStarted: (String url) {
            _handlePotentialCallbackUrl(url);
          },
          onUrlChange: (UrlChange change) {
            if (change.url != null) {
              _handlePotentialCallbackUrl(change.url!);
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            _handlePotentialCallbackUrl(request.url);
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));

    // Polling silencieux toutes les 3 secondes sur GET ${baseUrl}transactions/$trxId
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _checkTransactionStatus();
    });
  }

  void _handlePotentialCallbackUrl(String url) {
    if (_isFinished) return;
    final lower = url.toLowerCase();
    final hasConfiguredCallback =
        widget.callbackUrl.isNotEmpty && lower.startsWith(widget.callbackUrl.toLowerCase());
    final looksLikeCallback = lower.contains('callback') ||
        lower.contains('status=approved') ||
        lower.contains('status=declined') ||
        lower.contains('status=canceled');

    if (hasConfiguredCallback || looksLikeCallback) {
      _checkTransactionStatus(forceOnce: true);
    }
  }

  Future<void> _checkTransactionStatus({bool forceOnce = false}) async {
    if (_isFinished || (_isChecking && !forceOnce)) return;
    _isChecking = true;
    try {
      final resp = await http
          .get(
            Uri.parse('${widget.baseUrl}transactions/${widget.trxId}'),
            headers: {
              'Authorization': 'Bearer ${widget.apiKey}',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final data = json.decode(resp.body) as Map<String, dynamic>;
        final trxMap = data['v1/transaction'] as Map<String, dynamic>?;
        final status = ((trxMap?['status'] as String?) ?? '').toLowerCase();

        if (status == 'approved' || status == 'transferred') {
          _finishWithResult('approved');
        } else if (status == 'declined' || status == 'canceled') {
          _finishWithResult(status);
        }
      }
    } catch (e) {
      log('FedaPayWebView polling error: $e');
    } finally {
      _isChecking = false;
    }
  }

  void _finishWithResult(String status) {
    if (_isFinished) return;
    _isFinished = true;
    _pollTimer?.cancel();
    if (mounted) {
      Get.back(result: status);
    }
  }

  Future<void> _confirmClose() async {
    final shouldClose = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Annuler le paiement ?', style: boldTextStyle(size: 16)),
        content: Text(
          'Voulez-vous vraiment fermer la page de paiement FedaPay ?',
          style: secondaryTextStyle(size: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(locale.value.no, style: boldTextStyle(color: appColorPrimary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(locale.value.yes, style: boldTextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldClose == true) {
      _finishWithResult('closed_by_user');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _confirmClose();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: appColorPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: _confirmClose,
            tooltip: 'Fermer',
          ),
          title: Text(
            'Paiement sécurisé FedaPay',
            style: boldTextStyle(size: 16, color: Colors.white),
          ),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: _progress < 1.0
                ? LinearProgressIndicator(
                    value: _progress > 0 ? _progress : null,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 3,
                  )
                : const SizedBox(height: 3),
          ),
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
