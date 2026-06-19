import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_item_model.dart';
import '../models/medical_package.dart';
import '../utils/app_logger.dart';
import 'interaction_intelligence_service.dart';

class CartService extends ChangeNotifier {
  static const String _storageKey = 'medi_carts';
  List<CartModel> _carts = [];
  bool _isLoaded = false;
  String? _lastAddError;
  bool _lastAddWasRuleViolation = false;

  List<CartModel> get carts => _carts;
  bool get isLoaded => _isLoaded;
  String? get lastAddError => _lastAddError;
  bool get lastAddWasRuleViolation => _lastAddWasRuleViolation;

  /// Only today's carts
  List<CartModel> get todayCarts {
    final now = DateTime.now();
    return _carts.where((c) {
      return c.createdAt.year == now.year &&
          c.createdAt.month == now.month &&
          c.createdAt.day == now.day;
    }).toList();
  }

  /// The latest (most recently created) cart that is still in 'creating' status for today.
  CartModel? get activeCart {
    final creating = todayCarts.where((c) => c.status == CartStatus.creating).toList();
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
        AppLogger.log('CartService: error loading carts: $e');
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

  /// Create a new package list with auto-generated name.
  Future<CartModel> createCart() async {
    final now = DateTime.now();
    final count = todayCarts.length + 1;
    final number = 'Package List $count';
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

  /// Ensures there's always an active cart. Auto-creates one if needed.
  Future<CartModel> getOrCreateActiveCart() async {
    if (activeCart != null) return activeCart!;
    return createCart();
  }

  /// Delete a cart by its id.
  Future<void> deleteCart(String cartId) async {
    _carts.removeWhere((c) => c.id == cartId);
    await _save();
    notifyListeners();
  }

  /// Rename a cart.
  Future<void> renameCart(String cartId, String newName) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    cart.number = newName;
    await _save();
    notifyListeners();
  }

  /// Attach the initial search query to track for memory.
  Future<void> setCartSearchQuery(String cartId, String query) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    if (cart.searchQuery == null && query.trim().isNotEmpty) {
      cart.searchQuery = query;
      await _save();
    }
  }

  /// Attach the patient type selected during interactive search
  Future<void> setCartPatientType(String cartId, String type) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    cart.patientType = type;
    await _save();
  }

  // ---------- Package operations ----------

  /// Add a package — auto-creates a cart if none exists.
  Future<bool> addPackageToCart(MedicalPackage pkg) async {
    final cart = await getOrCreateActiveCart();
    _lastAddError = null;
    _lastAddWasRuleViolation = false;

    // Avoid duplicates
    final exists = cart.packages.any((p) => p.packageCode == pkg.packageCode);
    if (exists) {
      _lastAddError = 'This package is already in the list';
      return false;
    }

    final validationMessage = _validateBookingRules(pkg, cart.packages);
    if (validationMessage != null) {
      _lastAddError = validationMessage;
      _lastAddWasRuleViolation = true;
      return false;
    }

    cart.packages.add(pkg);
    await _save();
    
    // 🧠 AI Learning: Record cart add signal
    InteractionIntelligenceService.recordCartAdd(
      packageCode: pkg.packageCode,
      searchQuery: cart.searchQuery,
    );
    
    notifyListeners();
    return true;
  }

  /// Force add a package after user confirms rule violation.
  Future<bool> forceAddPackageToCart(MedicalPackage pkg) async {
    final cart = await getOrCreateActiveCart();
    _lastAddError = null;
    _lastAddWasRuleViolation = false;

    final exists = cart.packages.any((p) => p.packageCode == pkg.packageCode);
    if (exists) {
      _lastAddError = 'This package is already in the list';
      return false;
    }

    cart.packages.add(pkg);
    await _save();
    
    // 🧠 AI Learning: Record cart add signal (forced)
    InteractionIntelligenceService.recordCartAdd(
      packageCode: pkg.packageCode,
      searchQuery: cart.searchQuery,
    );
    
    notifyListeners();
    return true;
  }

  String? _validateBookingRules(MedicalPackage candidate, List<MedicalPackage> existing) {
    final candidateFlags = _PackageFlags.fromPackage(candidate);
    final existingFlags = existing.map(_PackageFlags.fromPackage).toList();

    String cleanName(String name) => name.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final cName = cleanName(candidate.packageName);

    final hasStandaloneExisting = existingFlags.any((f) => f.isStandalone);
    if (candidateFlags.isStandalone && existing.isNotEmpty) {
      return 'Stand-alone packages cannot be booked with any other package.\n\nTrying to add:\n$cName (Stand-alone)\n\nConflict:\nYou already have other packages in the list.';
    }
    if (hasStandaloneExisting) {
      final standalonePkg = existing.firstWhere((p) => _PackageFlags.fromPackage(p).isStandalone);
      final eName = cleanName(standalonePkg.packageName);
      return 'Cannot add this package because a stand-alone package is already in the list.\n\nTrying to add:\n$cName\n\nConflicting with:\n$eName (Stand-alone)';
    }

    final hasMedicalManagementExisting = existingFlags.any((f) => f.isMedicalManagement);
    final hasSurgicalExisting = existingFlags.any((f) => f.isSurgical);
    if ((candidateFlags.isMedicalManagement && hasSurgicalExisting) ||
        (candidateFlags.isSurgical && hasMedicalManagementExisting)) {
      final conflictPkg = existing.firstWhere((p) {
        final f = _PackageFlags.fromPackage(p);
        return candidateFlags.isMedicalManagement ? f.isSurgical : f.isMedicalManagement;
      });
      final eName = cleanName(conflictPkg.packageName);
      final candidateType = candidateFlags.isMedicalManagement ? 'Medical Management' : 'Surgical Procedure';
      final conflictType = candidateFlags.isMedicalManagement ? 'Surgical Procedure' : 'Medical Management';
      return 'Surgical packages and Medical Management packages cannot be booked together.\n\nTrying to add:\n$cName ($candidateType)\n\nConflicting with:\n$eName ($conflictType)';
    }

    final hasRegularExisting = existingFlags.any((f) => f.isRegular);
    
    // Rule: Two regular packages cannot be added together
    // Exception: Stratification packages (rate=0 base + tier) and implant packages are exempt
    if (candidateFlags.isRegular && hasRegularExisting) {
      // Allow if the candidate is an implant package
      if (candidateFlags.isImplant) {
        // Implants can be added alongside a regular procedure
      }
      // Allow if either side is a stratification package (rate == 0 means it's a base that needs a tier)
      else if (candidate.rate == 0 || existing.any((p) => p.rate == 0 && _PackageFlags.fromPackage(p).isRegular)) {
        // Stratification pair: base (rate=0) + tier — allowed
      }
      // Allow if the candidate is an implant-related package (has implant data)
      else if (candidate.implant.isNotEmpty && candidate.implant.toUpperCase() != 'NO IMPLANT' && candidate.implant.toUpperCase() != 'NA') {
        // Implant companion package — allowed
      }
      else {
        final regularPkg = existing.firstWhere((p) => _PackageFlags.fromPackage(p).isRegular);
        final eName = cleanName(regularPkg.packageName);
        return 'Two or more regular packages cannot be added together.\n\nTrying to add:\n$cName (Regular)\n\nConflicting with:\n$eName (Regular)';
      }
    }

    if (candidateFlags.isAddon && !hasRegularExisting) {
      return 'Add-on package can only be booked along with a regular/surgery package.\n\nTrying to add:\n$cName (Add-on)\n\nMissing:\nA regular or surgical procedure is required first.';
    }

    if (candidateFlags.isImplant && !hasSurgicalExisting && !hasRegularExisting) {
      return 'Implant package can only be booked with a compatible procedure package.\n\nTrying to add:\n$cName (Implant)\n\nMissing:\nA compatible regular or surgical procedure is required first.';
    }

    if (candidateFlags.isExtendedLos && !hasSurgicalExisting) {
      return 'Extended LOS can only be booked along with a surgery package.\n\nTrying to add:\n$cName (Extended LOS)\n\nMissing:\nA surgical procedure is required first.';
    }

    return null;
  }

  /// Remove a package from a cart.
  Future<void> removePackageFromCart(String cartId, String packageCode) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    cart.packages.removeWhere((p) => p.packageCode == packageCode);
    await _save();
    
    // 🧠 AI Learning: Record cart remove signal
    InteractionIntelligenceService.recordCartRemove(
      packageCode: packageCode,
      searchQuery: cart.searchQuery,
    );
    
    notifyListeners();
  }

  // ---------- Pricing ----------

  /// Total price of all packages in a cart.
  num getTotalPrice(CartModel cart) {
    return cart.packages.fold<num>(0, (sum, pkg) => sum + pkg.rate);
  }

  /// Check if any package has zero price (needs stratification check).
  bool hasZeroPricePackage(CartModel cart) {
    return cart.packages.any((p) => p.rate == 0);
  }

  // ---------- Checklist operations ----------

  /// Generate checklist – moves cart status to checklistGenerated.
  Future<void> generateChecklist(String cartId) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    cart.status = CartStatus.checklistGenerated;
    await _save();
    notifyListeners();
  }

  /// Toggle a pre-auth doc as completed/uncompleted.
  void togglePreAuthDoc(String cartId, String docLine) {
    togglePreAuthDocs(cartId, [docLine]);
  }

  /// Toggle multiple pre-auth docs as a single synced action.
  void togglePreAuthDocs(String cartId, Iterable<String> docLines) {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    if (cart.isChecklistDone) return;

    final keys = docLines.toSet();
    if (keys.isEmpty) return;

    final shouldUncheck = keys.any(cart.completedPreAuthDocs.contains);
    if (shouldUncheck) {
      cart.completedPreAuthDocs.removeWhere(keys.contains);
    } else {
      cart.completedPreAuthDocs.addAll(keys);
    }
    _save();
    notifyListeners();
  }

  /// Toggle a claim doc as completed/uncompleted.
  void toggleClaimDoc(String cartId, String docLine) {
    toggleClaimDocs(cartId, [docLine]);
  }

  /// Toggle multiple claim docs as a single synced action.
  void toggleClaimDocs(String cartId, Iterable<String> docLines) {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
    if (cart.isChecklistDone) return;

    final keys = docLines.toSet();
    if (keys.isEmpty) return;

    final shouldUncheck = keys.any(cart.completedClaimDocs.contains);
    if (shouldUncheck) {
      cart.completedClaimDocs.removeWhere(keys.contains);
    } else {
      cart.completedClaimDocs.addAll(keys);
    }
    _save();
    notifyListeners();
  }

  /// Mark checklist as done – no more changes allowed.
  Future<void> markChecklistDone(String cartId) async {
    final cart = _carts.where((c) => c.id == cartId).firstOrNull;
    if (cart == null) return;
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

class _PackageFlags {
  final bool isMedicalManagement;
  final bool isStandalone;
  final bool isAddon;
  final bool isImplant;
  final bool isExtendedLos;
  final bool isSurgical;

  const _PackageFlags({
    required this.isMedicalManagement,
    required this.isStandalone,
    required this.isAddon,
    required this.isImplant,
    required this.isExtendedLos,
    required this.isSurgical,
  });

  bool get isRegular => !isMedicalManagement && !isStandalone && !isAddon && !isExtendedLos && !isImplant;

  factory _PackageFlags.fromPackage(MedicalPackage pkg) {
    final text = '${pkg.packageCategory} ${pkg.packageName} ${pkg.packageStratification}'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    bool containsAny(List<String> terms) {
      final combined = '${pkg.packageName} ${pkg.speciality} ${pkg.packageCategory} ${pkg.packageCode}'.toLowerCase();
      for (final t in terms) {
        if (combined.contains(t)) return true;
      }
      return false;
    }

    final categoryUpper = pkg.packageCategory.toUpperCase();
    final nameUpper = pkg.packageName.toUpperCase();
    
    final isStandalone = categoryUpper == 'STAND ALONE' || 
                         categoryUpper.contains('STAND ALONE') ||
                         nameUpper.contains('[STAND ALONE]') || 
                         nameUpper.contains('[STAND-ALONE]') ||
                         nameUpper.contains('[STAND- ALONE]');

    final isMedicalManagement = containsAny(['medical management', 'conservative', 'non surgical', 'non-surgical']);
    
    final isAddon = categoryUpper.contains('ADD ON') ||
                    categoryUpper.contains('ADD-ON') ||
                    nameUpper.contains('[ADD ON') ||
                    nameUpper.contains('[ADD-ON') ||
                    nameUpper.contains('[ADD - ON') ||
                    containsAny(['add on', 'addon']);
    final implantField = pkg.implant.toUpperCase();
    final isImplant = implantField.contains('IMPLANT') && !implantField.contains('NO IMPLANT');
    final isExtendedLos =
        containsAny(['extended los', 'extended length of stay', 'length of stay extension']);

    final hasSurgeryKeyword = containsAny([
      'surgery',
      'surgical',
      'procedure',
      'operative',
      'operation',
      'ectomy',
      'otomy',
      'plasty',
      'arthroscopy',
      'laparoscopy',
    ]);
    final isSurgical =
        !isMedicalManagement && !isStandalone && !isAddon && !isExtendedLos && hasSurgeryKeyword;

    return _PackageFlags(
      isMedicalManagement: isMedicalManagement,
      isStandalone: isStandalone,
      isAddon: isAddon,
      isImplant: isImplant,
      isExtendedLos: isExtendedLos,
      isSurgical: isSurgical,
    );
  }
}