import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_item_model.dart';
import '../models/medical_package.dart';

class CartService extends ChangeNotifier {
  static const String _storageKey = 'medi_carts';
  List<CartModel> _carts = [];
  bool _isLoaded = false;

  List<CartModel> get carts => _carts;
  bool get isLoaded => _isLoaded;

  /// Only today's carts
  List<CartModel> get todayCarts {
    final now = DateTime.now();
    return _carts.where((c) {
      return c.createdAt.year == now.year &&
          c.createdAt.month == now.month &&
          c.createdAt.day == now.day;
    }).toList();
  }

  /// The latest (most recently created) cart that is still in 'creating' status.
  CartModel? get activeCart {
    final creating = _carts.where((c) => c.status == CartStatus.creating).toList();
    if (creating.isEmpty) return null;
    creating.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return creating.first;
  }

  // ---------- Load / Save ----------

  Future<void> loadCarts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final List decoded = jsonDecode(raw);
        _carts = decoded.map((e) => CartModel.fromJson(e)).toList();
      } catch (e) {
        debugPrint('CartService: error loading carts: $e');
        _carts = [];
      }
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_carts.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  // ---------- Cart CRUD ----------

  /// Create a new cart with an auto-generated number.
  Future<CartModel> createCart() async {
    final now = DateTime.now();
    final number = 'CART-${now.millisecondsSinceEpoch.toString().substring(7)}';
    final cart = CartModel(
      id: now.millisecondsSinceEpoch.toString(),
      number: number,
      createdAt: now,
    );
    _carts.add(cart);
    await _save();
    notifyListeners();
    return cart;
  }

  /// Delete a cart by its id.
  Future<void> deleteCart(String cartId) async {
    _carts.removeWhere((c) => c.id == cartId);
    await _save();
    notifyListeners();
  }

  /// Rename a cart.
  Future<void> renameCart(String cartId, String newName) async {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    cart.number = newName;
    await _save();
    notifyListeners();
  }

  // ---------- Package operations ----------

  /// Add a package to the latest active (creating) cart.
  Future<bool> addPackageToCart(MedicalPackage pkg) async {
    final cart = activeCart;
    if (cart == null) return false;

    // Avoid duplicates
    final exists = cart.packages.any((p) => p.packageCode == pkg.packageCode);
    if (exists) return false;

    cart.packages.add(pkg);
    await _save();
    notifyListeners();
    return true;
  }

  /// Remove a package from a cart.
  Future<void> removePackageFromCart(String cartId, String packageCode) async {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    cart.packages.removeWhere((p) => p.packageCode == packageCode);
    await _save();
    notifyListeners();
  }

  // ---------- Checklist operations ----------

  /// Generate checklist – moves cart status to checklistGenerated.
  Future<void> generateChecklist(String cartId) async {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    cart.status = CartStatus.checklistGenerated;
    await _save();
    notifyListeners();
  }

  /// Toggle a pre-auth doc as completed/uncompleted.
  void togglePreAuthDoc(String cartId, String docLine) {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    if (cart.isChecklistDone) return;
    if (cart.completedPreAuthDocs.contains(docLine)) {
      cart.completedPreAuthDocs.remove(docLine);
    } else {
      cart.completedPreAuthDocs.add(docLine);
    }
    _save();
    notifyListeners();
  }

  /// Toggle a claim doc as completed/uncompleted.
  void toggleClaimDoc(String cartId, String docLine) {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    if (cart.isChecklistDone) return;
    if (cart.completedClaimDocs.contains(docLine)) {
      cart.completedClaimDocs.remove(docLine);
    } else {
      cart.completedClaimDocs.add(docLine);
    }
    _save();
    notifyListeners();
  }

  /// Mark checklist as done – no more changes allowed.
  Future<void> markChecklistDone(String cartId) async {
    final cart = _carts.firstWhere((c) => c.id == cartId);
    cart.status = CartStatus.done;
    await _save();
    notifyListeners();
  }

  /// Gather all unique pre-auth doc lines from a cart's packages.
  List<String> getPreAuthDocs(CartModel cart) {
    final docs = <String>{};
    for (final pkg in cart.packages) {
      final lines = pkg.preAuthDocument
          .split('\n')
          .map((l) => l.replaceFirst(RegExp(r'^•\s*'), '').trim())
          .where((l) => l.isNotEmpty);
      docs.addAll(lines);
    }
    return docs.toList()..sort();
  }

  /// Gather all unique claim doc lines from a cart's packages.
  List<String> getClaimDocs(CartModel cart) {
    final docs = <String>{};
    for (final pkg in cart.packages) {
      final lines = pkg.claimDocument
          .split('\n')
          .map((l) => l.replaceFirst(RegExp(r'^•\s*'), '').trim())
          .where((l) => l.isNotEmpty);
      docs.addAll(lines);
    }
    return docs.toList()..sort();
  }
}
