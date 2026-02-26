import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../services/api_client.dart';

enum LoadingState { idle, loading, error, success }

class ProductRepository extends ChangeNotifier {
  List<Product> _products = [];
  LoadingState _state = LoadingState.idle;
  String _errorMessage = '';
  bool _fromCache = false;

  List<Product> get products => _products;
  LoadingState get state => _state;
  String get errorMessage => _errorMessage;
  bool get fromCache => _fromCache;

  // Charger depuis cache puis API
  Future<void> loadProducts() async {
    _state = LoadingState.loading;
    _fromCache = false;
    notifyListeners();

    // 1. Essayer le cache d'abord
    await _loadFromCache();

    // 2. Rafraichir depuis l'API
    try {
      final response = await ApiClient.dio.get('/posts');
      final List data = response.data as List;
      _products = data.take(20).map((e) => Product.fromJson(e)).toList();
      _state = LoadingState.success;
      _fromCache = false;
      await _saveToCache();
    } catch (e) {
      if (_products.isEmpty) {
        _state = LoadingState.error;
        _errorMessage = 'Impossible de charger les produits. Verifiez votre connexion.';
      } else {
        _state = LoadingState.success;
        _fromCache = true;
      }
    }
    notifyListeners();
  }

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('products_cache');
      if (cached != null) {
        final List data = jsonDecode(cached) as List;
        _products = data.map((e) => Product.fromJson(e)).toList();
        _fromCache = true;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveToCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_products.map((p) => p.toJson()).toList());
      await prefs.setString('products_cache', encoded);
    } catch (_) {}
  }

  Future<Product?> getById(int id) async {
    try {
      final response = await ApiClient.dio.get('/posts/$id');
      return Product.fromJson(response.data);
    } catch (e) {
      // Retourner depuis la liste locale si erreur
      try {
        return _products.firstWhere((p) => p.id == id);
      } catch (_) {
        return null;
      }
    }
  }

  Future<bool> create(String title, String body) async {
    try {
      final response = await ApiClient.dio.post('/posts', data: {
        'title': title,
        'body': body,
        'userId': 1,
      });
      final newProduct = Product.fromJson(response.data);
      _products.insert(0, newProduct);
      await _saveToCache();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> update(int id, String title, String body) async {
    try {
      final response = await ApiClient.dio.put('/posts/$id', data: {
        'id': id,
        'title': title,
        'body': body,
        'userId': 1,
      });
      final updated = Product.fromJson(response.data);
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = updated;
      }
      await _saveToCache();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await ApiClient.dio.delete('/posts/$id');
      _products.removeWhere((p) => p.id == id);
      await _saveToCache();
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }
}