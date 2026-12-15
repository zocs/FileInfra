import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/support_store.dart';

class SupportDialog extends StatefulWidget {
  final String language;
  final SupportStore? store;
  const SupportDialog({super.key, required this.language, this.store});
  @override
  State<SupportDialog> createState() => _SupportDialogState();
}

class _SupportDialogState extends State<SupportDialog> {
  late final store = widget.store ?? SupportStore();
  List<CoffeeProduct> products = [];
  bool loading = true;
  bool busy = false;
  bool pending = false;
  String? status;
  AppLocalizations get l10n => AppLocalizations(widget.language);
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      status = null;
    });
    try {
      final fetched = await store.products();
      if (!mounted) return;
      setState(() {
        products = fetched;
        status = fetched.isEmpty ? 'support.unavailable' : null;
      });
    } catch (_) {
      if (mounted) setState(() => status = 'support.unavailable');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> buy(CoffeeProduct product) async {
    if (busy || pending) return;
    setState(() {
      busy = true;
      status = null;
    });
    try {
      final result = await store.purchase(product);
      if (!mounted) return;
      setState(() {
        pending = result == 'pending';
        status = result == 'cancelled' ? null : 'support.$result';
      });
    } catch (_) {
      if (mounted) setState(() => status = 'support.failed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(l10n.t('support.title')),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.t('support.description')),
              const SizedBox(height: 16),
              if (loading || busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              if (!loading)
                for (final product in products)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: busy || pending ? null : () => buy(product),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            '${l10n.t(product.labelKey)} · ${product.price}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
              if (status != null)
                Text(l10n.t(status!), textAlign: TextAlign.center),
              if (!loading && products.isEmpty)
                TextButton(
                  onPressed: load,
                  child: Text(l10n.t('support.retry')),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    ),
  );
}
