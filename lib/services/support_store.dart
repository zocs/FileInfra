import 'dart:io';
import 'package:flutter/services.dart';

class CoffeeProduct {
  final String id;
  final String price;
  const CoffeeProduct(this.id, this.price);
  String get labelKey => 'support.${id.split('.').last}';
}

class SupportStore {
  static const channel = MethodChannel('cc.merr.fileinfra/support');
  static const productIds = {
    'cc.merr.fileinfra.coffee.small',
    'cc.merr.fileinfra.coffee.medium',
    'cc.merr.fileinfra.coffee.large',
  };
  Future<bool> available() async {
    if (!(Platform.isIOS || Platform.isMacOS)) return false;
    try {
      return await channel.invokeMethod<bool>('available') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<List<CoffeeProduct>> products() async {
    final rows =
        await channel
            .invokeListMethod<dynamic>('products')
            .timeout(const Duration(seconds: 20)) ??
        [];
    return rows
        .whereType<Map>()
        .where(
          (row) => productIds.contains(row['id']) && row['price'] is String,
        )
        .map(
          (row) => CoffeeProduct(row['id'] as String, row['price'] as String),
        )
        .toList();
  }

  Future<String> purchase(CoffeeProduct product) async {
    if (!productIds.contains(product.id)) {
      throw ArgumentError('Unknown support product');
    }
    final result = await channel.invokeMethod<String>('purchase', product.id);
    if (!{'purchased', 'pending', 'cancelled'}.contains(result)) {
      throw PlatformException(code: 'unknown_result');
    }
    return result!;
  }
}
