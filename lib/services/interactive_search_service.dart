import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import 'ai_usage_tracker_service.dart';
import 'interaction_intelligence_service.dart';
import '../utils/rate_limiter.dart';

/// Models for interactive search flow
class SearchOption {
  final String id;
  final String label;
  final String description;
  final String? specialty;
  final String? code;
  final double? rate;
  final String? reasoning;
  final int? rank;

  SearchOption({
    required this.id,
    required this.label,
    required this.description,
    this.specialty,
    this.code,
    this.rate,
    this.reasoning,
    this.rank,
  });

  factory SearchOption.fromJson(Map<String, dynamic> json) {
    int? parsedRank;
    final dynamic rawRank = json['rank'];
    if (rawRank is int) {
      parsedRank = rawRank;
    } else if (rawRank is String) {
      parsedRank = int.tryParse(rawRank);
    }

    return SearchOption(
      id: json['id'] ?? '',
      label: json['label'] ?? '',
      description: json['description'] ?? '',
      specialty: json['specialty'],
      code: json['code'],
      rate: json['rate']?.toDouble(),
      reasoning: json['reasoning'] ?? json['reason'],
      rank: parsedRank,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'description': description,
      'specialty': specialty,
      'code': code,
      'rate': rate,
      'reasoning': reasoning,
      'rank': rank,
    };
  }
}

class SearchStep {
  final int stepNumber;
  final String stepName;
  final String description;
  final List<SearchOption> options;
  final bool requiresUserSelection;
  final Map<String, dynamic>? context;

  SearchStep({
    required this.stepNumber,
    required this.stepName,
    required this.description,
    required this.options,
    required this.requiresUserSelection,
    this.context,
  });

  factory SearchStep.fromJson(Map<String, dynamic> json) {
    return SearchStep(
      stepNumber: json['step_number'] ?? 0,
      stepName: json['step_name'] ?? '',
      description: json['description'] ?? '',
      options: (json['options'] as List<dynamic>?)
              ?.map((o) => SearchOption.fromJson(o as Map<String, dynamic>))
              .toList() ??
          [],
      requiresUserSelection: json['requires_user_selection'] ?? true,
      context: json['context'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'step_number': stepNumber,
      'step_name': stepName,
      'description': description,
      'options': options.map((o) => o.toJson()).toList(),
      'requires_user_selection': requiresUserSelection,
      'context': context,
    };
  }
}

class InteractiveSearchStartResponse {
  final String sessionId;
  final String query;
  final List<String> parsedTerms;
  final SearchStep? currentStep;
  final String message;
  final String? status;
  final FinalPackageRecommendation? finalRecommendation;

  InteractiveSearchStartResponse({
    required this.sessionId,
    required this.query,
    required this.parsedTerms,
    this.currentStep,
    required this.message,
    this.status,
    this.finalRecommendation,
  });

  factory InteractiveSearchStartResponse.fromJson(Map<String, dynamic> json) {
    return InteractiveSearchStartResponse(
      sessionId: json['session_id'] ?? '',
      query: json['query'] ?? '',
      parsedTerms: List<String>.from(json['parsed_terms'] ?? []),
      currentStep: json['current_step'] != null ? SearchStep.fromJson(json['current_step']) : null,
      message: json['message'] ?? '',
      status: json['status'],
      finalRecommendation: json['final_recommendation'] != null
          ? FinalPackageRecommendation.fromJson(json['final_recommendation'])
          : null,
    );
  }
}

class TermGroup {
  final String term;
  final Map<String, dynamic>? mainPackage;
  final List<Map<String, dynamic>> implantPackages;
  final List<Map<String, dynamic>> stratificationPackages;
  final double subtotal;

  TermGroup({
    required this.term,
    this.mainPackage,
    this.implantPackages = const [],
    this.stratificationPackages = const [],
    this.subtotal = 0,
  });

  factory TermGroup.fromJson(Map<String, dynamic> json) {
    return TermGroup(
      term: json['term'] ?? '',
      mainPackage: json['main_package'],
      implantPackages: (json['implant_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      stratificationPackages: (json['stratification_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      subtotal: (json['subtotal'] is num) ? (json['subtotal'] as num).toDouble() : 0,
    );
  }
}

class FinalPackageRecommendation {
  final Map<String, dynamic>? mainPackage;
  final List<Map<String, dynamic>> selectedPackages;
  final Map<String, dynamic>? implantPackage;
  final List<Map<String, dynamic>> implantPackages;
  final Map<String, dynamic>? stratificationPackage;
  final List<Map<String, dynamic>> stratificationPackages;
  final List<Map<String, dynamic>> addonPackages;
  final List<TermGroup> termGroups;
  final List<String> blockedRules;
  final String approvalLikelihood;
  final String doctorReasoning;

  FinalPackageRecommendation({
    this.mainPackage,
    this.selectedPackages = const [],
    this.implantPackage,
    this.implantPackages = const [],
    this.stratificationPackage,
    this.stratificationPackages = const [],
    this.addonPackages = const [],
    this.termGroups = const [],
    this.blockedRules = const [],
    this.approvalLikelihood = 'MEDIUM',
    this.doctorReasoning = '',
  });

  factory FinalPackageRecommendation.fromJson(Map<String, dynamic> json) {
    return FinalPackageRecommendation(
      mainPackage: json['main_package'],
      selectedPackages: (json['selected_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      implantPackage: json['implant_package'],
      implantPackages: (json['implant_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      stratificationPackage: json['stratification_package'],
      stratificationPackages: (json['stratification_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      addonPackages: (json['addon_packages'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [],
      termGroups: (json['term_groups'] as List?)?.map((e) => TermGroup.fromJson(e as Map<String, dynamic>)).toList() ?? [],
      blockedRules: List<String>.from(json['blocked_rules'] ?? []),
      approvalLikelihood: json['approval_likelihood'] ?? 'MEDIUM',
      doctorReasoning: json['doctor_reasoning'] ?? '',
    );
  }

  double get totalCost {
    double asRate(Map<String, dynamic>? pkg) {
      if (pkg == null) return 0;
      final dynamic raw = pkg['rate'] ?? pkg['RATE'] ?? pkg['Rate'];
      if (raw is num) return raw.toDouble();
      if (raw is String) {
        return double.tryParse(raw.replaceAll(',', '').trim()) ?? 0;
      }
      return 0;
    }

    double total = 0;
    if (selectedPackages.isNotEmpty) {
      for (var pkg in selectedPackages) {
        total += asRate(pkg);
      }
    } else {
      total += asRate(mainPackage);
    }
    if (implantPackages.isNotEmpty) {
      for (var pkg in implantPackages) {
        total += asRate(pkg);
      }
    } else if (implantPackage != null) {
      total += asRate(implantPackage);
    }

    if (stratificationPackages.isNotEmpty) {
      for (var pkg in stratificationPackages) {
        total += asRate(pkg);
      }
    } else if (stratificationPackage != null) {
      total += asRate(stratificationPackage);
    }

    for (var addon in addonPackages) {
      total += asRate(addon);
    }
    return total;
  }
}

class SelectionResponse {
  final bool success;
  final String message;
  final SearchStep? nextStep;
  final bool flowComplete;
  final FinalPackageRecommendation? finalRecommendation;

  SelectionResponse({
    required this.success,
    required this.message,
    this.nextStep,
    required this.flowComplete,
    this.finalRecommendation,
  });

  factory SelectionResponse.fromJson(Map<String, dynamic> json) {
    return SelectionResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      nextStep: json['next_step'] != null
          ? SearchStep.fromJson(json['next_step'])
          : null,
      flowComplete: json['flow_complete'] ?? false,
      finalRecommendation: json['final_recommendation'] != null
          ? FinalPackageRecommendation.fromJson(json['final_recommendation'])
          : null,
    );
  }
}

class FlowStatusResponse {
  final String sessionId;
  final String query;
  final int currentStepNumber;
  final int totalSteps;
  final Map<String, dynamic> selectionsMade;
  final List<String> violations;
  final bool flowComplete;

  FlowStatusResponse({
    required this.sessionId,
    required this.query,
    required this.currentStepNumber,
    required this.totalSteps,
    required this.selectionsMade,
    this.violations = const [],
    required this.flowComplete,
  });

  factory FlowStatusResponse.fromJson(Map<String, dynamic> json) {
    return FlowStatusResponse(
      sessionId: json['session_id'] ?? '',
      query: json['query'] ?? '',
      currentStepNumber: json['current_step_number'] ?? 0,
      totalSteps: json['total_steps'] ?? 0,
      selectionsMade: json['selections_made'] ?? {},
      violations: List<String>.from(json['violations'] ?? []),
      flowComplete: json['flow_complete'] ?? false,
    );
  }

  double get progressPercentage {
    if (totalSteps == 0) return 0;
    return (currentStepNumber + 1) / totalSteps;
  }
}

/// Service for interactive search API calls
class InteractiveSearchService extends ChangeNotifier {
  final String? apiBaseUrl;
  late http.Client _httpClient;

  String? _currentSessionId;
  SearchStep? _currentStep;
  List<SearchOption> _currentOptions = [];
  List<String> _parsedTerms = [];
  Map<String, dynamic> _selections = {};
  bool _isLoading = false;
  String? _error;
  String _startMessage = '';
  FinalPackageRecommendation? _finalRecommendation;
  String? _patientType;
  String? _currentScheme;
  bool _isProMode = false;
  String? _query;

  String? get query => _query;

  Future<void> saveDraftToPrefs() async {
    if (_currentSessionId == null || _currentStep == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ssp_draft_session_id', _currentSessionId!);
      await prefs.setString('ssp_draft_query', _query ?? '');
      await prefs.setString('ssp_draft_step', jsonEncode(_currentStep!.toJson()));
      await prefs.setStringList('ssp_draft_parsed_terms', _parsedTerms);
      await prefs.setBool('ssp_draft_is_pro', _isProMode);
      await prefs.setString('ssp_draft_patient_type', _patientType ?? '');
      await prefs.setString('ssp_draft_current_scheme', _currentScheme ?? '');
    } catch (e) {
      // ignore
    }
  }

  Future<void> clearDraftFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('ssp_draft_session_id');
      await prefs.remove('ssp_draft_query');
      await prefs.remove('ssp_draft_step');
      await prefs.remove('ssp_draft_parsed_terms');
      await prefs.remove('ssp_draft_is_pro');
      await prefs.remove('ssp_draft_patient_type');
      await prefs.remove('ssp_draft_current_scheme');
    } catch (e) {
      // ignore
    }
  }

  void restoreSession({
    required String sessionId,
    required String queryText,
    required SearchStep currentStep,
    required List<SearchOption> currentOptions,
    required List<String> parsedTerms,
    required String? patientType,
    required String? currentScheme,
    required bool isPro,
  }) {
    _currentSessionId = sessionId;
    _query = queryText;
    _currentStep = currentStep;
    _currentOptions = currentOptions;
    _parsedTerms = parsedTerms;
    _selections = {};
    _patientType = patientType;
    _currentScheme = currentScheme;
    _isProMode = isPro;
    _finalRecommendation = null;
    _error = null;
    notifyListeners();
  }

  // Client-side rate limiter: 6 requests/min, 30 requests/hour
  static final RateLimiter _rateLimiter = RateLimiter(maxPerMinute: 6, maxPerHour: 30);

  // Getters
  String? get currentSessionId => _currentSessionId;
  SearchStep? get currentStep => _currentStep;
  List<SearchOption> get currentOptions => _currentOptions;
  List<String> get parsedTerms => _parsedTerms;
  Map<String, dynamic> get selections => _selections;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get startMessage => _startMessage;
  FinalPackageRecommendation? get finalRecommendation => _finalRecommendation;
  String? get patientType => _patientType;
  String? get currentScheme => _currentScheme;
  bool get isProMode => _isProMode;
  bool get isComplete => _finalRecommendation != null;
  bool get hasError => _error != null && _error!.isNotEmpty;
  
  void clearError() {
    _error = null;
    notifyListeners();
  }
  
  void setError(String? value) {
    _error = value;
    notifyListeners();
  }

  InteractiveSearchService({this.apiBaseUrl}) {
    _httpClient = http.Client();
  }

  List<SearchOption> _sortedOptions(List<SearchOption> input) {
    final options = List<SearchOption>.from(input);
    options.sort((a, b) {
      final ra = a.rank ?? 1 << 30;
      final rb = b.rank ?? 1 << 30;
      if (ra != rb) return ra.compareTo(rb);
      return a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });
    return options;
  }

  /// Analyze query with AI to get a medical summary and keywords
  Future<Map<String, dynamic>?> analyzeQuery(String query) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final limitStatus = await AiUsageTrackerService.getLimitStatus();
      if (!limitStatus.allowed) {
        _error = 'Today\'s AI limit reached (${limitStatus.usedToday}/${limitStatus.limit}). Please contact Super Admin.';
        _isLoading = false;
        notifyListeners();
        return null;
      }

      final url = Uri.parse('${apiBaseUrl ?? AppConfig.baseUrl}/interactive-search/analyze-query');
      final body = {'query': query};

      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 45));

      if (response.statusCode == 200) {
        _isLoading = false;
        notifyListeners();
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        _isLoading = false;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Start a new interactive search flow
  Future<bool> startSearch({
    required String query,
    String? procedure,
    String? disease,
    List<String> symptoms = const [],
    int patientAge = 0,
    String? patientGender,
    String? patientType,
    String? scheme,
    bool isPro = false,
  }) async {
    _isLoading = true;
    _error = null;
    _startMessage = '';
    _patientType = patientType;
    _currentScheme = scheme;
    _isProMode = isPro;
    notifyListeners();

    try {
      // Client-side rate limiting to prevent API abuse
      if (!_rateLimiter.tryConsume()) {
        final waitSecs = _rateLimiter.secondsUntilAvailable;
        _error = 'Too many requests. Please wait ${waitSecs}s before trying again.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final limitStatus = await AiUsageTrackerService.getLimitStatus();
      if (!limitStatus.allowed) {
        _error = 'Today\'s AI limit reached (${limitStatus.usedToday}/${limitStatus.limit}). Please contact Super Admin.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final endpoint = _isProMode ? '/pro-interactive-search/start' : '/interactive-search/start';
      final url = Uri.parse('${apiBaseUrl ?? AppConfig.baseUrl}$endpoint');
      
      final body = {
        'query': query,
        'procedure': procedure ?? '',
        'disease': disease ?? '',
        'symptoms': symptoms,
        'patient_age': patientAge,
        'patient_gender': patientGender ?? '',
        'patient_type': patientType ?? '',
        'scheme': scheme ?? '',
      };

      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final jsonBody = jsonDecode(response.body);
        final responseData = InteractiveSearchStartResponse.fromJson(jsonBody);

        _currentSessionId = responseData.sessionId;
        _currentStep = responseData.currentStep;
        if (responseData.currentStep != null) {
          _currentOptions = _sortedOptions(responseData.currentStep!.options);
        } else {
          _currentOptions = [];
        }
        _parsedTerms = responseData.parsedTerms;
        _startMessage = responseData.message;
        _selections = {};
        _query = query;

        // If the start message contains a violation, set the error state
        // so the UI can show the warning screen while still having a valid session.
        if (responseData.message.toUpperCase().contains('VIOLATION')) {
          _error = responseData.message;
        }

        // Track interactive smart search usage similarly to standard smart search.
        final promptTokens = (query.length / 4).ceil();
        final completionTokens = (response.body.length / 4).ceil();
        await AiUsageTrackerService.recordSmartSearch(
          promptTokens: promptTokens,
          completionTokens: completionTokens,
        );

        // 🧠 AI Learning: Record SSP flow start signal
        InteractionIntelligenceService.recordSSPStart(
          query: query,
          parsedTerms: responseData.parsedTerms,
          isPro: isPro,
          patientType: patientType,
          scheme: scheme,
        );

        if (responseData.status == 'complete' && responseData.finalRecommendation != null) {
          _finalRecommendation = responseData.finalRecommendation;
          await clearDraftFromPrefs();
        } else {
          await saveDraftToPrefs();
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        String? detail;
        try {
          final parsed = jsonDecode(response.body);
          if (parsed is Map<String, dynamic>) {
            detail = parsed['detail']?.toString();
          }
        } catch (_) {
          // Ignore parse errors and fallback to status-only message.
        }
        _error = detail != null && detail.isNotEmpty
            ? detail
            : 'Failed to start search: ${response.statusCode} - ${response.body}';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Get the current step
  Future<bool> getCurrentStep() async {
    if (_currentSessionId == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final endpoint = _isProMode ? '/pro-interactive-search/$_currentSessionId/step' : '/interactive-search/$_currentSessionId/step';
      final url = Uri.parse(
        '${apiBaseUrl ?? AppConfig.baseUrl}$endpoint',
      );

      final response = await _httpClient.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['status'] == 'complete') {
          _finalRecommendation = FinalPackageRecommendation.fromJson(
            data['final_recommendation'] ?? {},
          );
          await clearDraftFromPrefs();
          _isLoading = false;
          notifyListeners();
          return true;
        }

        _currentStep = SearchStep.fromJson(data);
        _currentOptions = _sortedOptions(_currentStep?.options ?? []);
        await saveDraftToPrefs();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Failed to get step: ${response.statusCode} - ${response.body}';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Submit a selection for the current step
  Future<bool> submitSelection(
    String optionId, {
    String? notes,
    Map<String, dynamic>? manualPackage,
  }) async {
    if (_currentSessionId == null) return false;
    if (_isLoading) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final endpoint = _isProMode ? '/pro-interactive-search/$_currentSessionId/select' : '/interactive-search/$_currentSessionId/select';
      final url = Uri.parse(
        '${apiBaseUrl ?? AppConfig.baseUrl}$endpoint',
      );

      final body = {
        'option_id': optionId,
        'notes': notes,
        if (manualPackage != null) 'manual_package': manualPackage,
      };

      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final selectionResponse = SelectionResponse.fromJson(
          jsonDecode(response.body),
        );

        if (!selectionResponse.success) {
          _error = selectionResponse.message;
          _isLoading = false;
          notifyListeners();
          return false;
        }

        // Store selection
        final stepNum = _currentStep?.stepNumber ?? 0;
        _selections['step_$stepNum'] = optionId;

        // 🧠 AI Learning: Record step selection signal
        final selectedOption = _currentOptions.where((o) => o.id == optionId).firstOrNull;
        InteractionIntelligenceService.recordSSPStepSelection(
          query: _query ?? '',
          stepNumber: stepNum,
          stepName: _currentStep?.stepName ?? '',
          selectedOptionId: optionId,
          selectedOptionLabel: selectedOption?.label ?? optionId,
          allOptionIds: _currentOptions.map((o) => o.id).toList(),
          isPro: _isProMode,
        );

        if (selectionResponse.flowComplete) {
          _finalRecommendation = selectionResponse.finalRecommendation;

          // 🧠 AI Learning: Record SSP flow completion signal
          _recordFlowCompleteSignal();

          await clearDraftFromPrefs();
          _isLoading = false;
          notifyListeners();
          return true;
        }

        if (selectionResponse.nextStep != null) {
          _currentStep = selectionResponse.nextStep;
          _currentOptions = _sortedOptions(selectionResponse.nextStep!.options);
          await saveDraftToPrefs();
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Failed to submit selection: ${response.statusCode} - ${response.body}';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Undo the last selection made in the flow
  Future<bool> undoLastSelection() async {
    if (_currentSessionId == null) return false;

    _isLoading = true;
    notifyListeners();

    try {
      final endpoint = _isProMode ? '/pro-interactive-search/$_currentSessionId/undo' : '/interactive-search/$_currentSessionId/undo';
      final url = Uri.parse(
        '${apiBaseUrl ?? AppConfig.baseUrl}$endpoint',
      );

      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['current_step'] != null) {
          _currentStep = SearchStep.fromJson(data['current_step']);
          _currentOptions = _sortedOptions(_currentStep!.options);
          
          // Remove from local selections
          final stepNum = _currentStep!.stepNumber - 1;
          _selections.remove('step_$stepNum');
          await saveDraftToPrefs();
        }
        
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Failed to undo selection: ${response.statusCode} - ${response.body}';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error during undo: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Get flow status
  Future<FlowStatusResponse?> getFlowStatus() async {
    if (_currentSessionId == null) return null;

    try {
      final endpoint = _isProMode ? '/pro-interactive-search/$_currentSessionId/status' : '/interactive-search/$_currentSessionId/status';
      final url = Uri.parse(
        '${apiBaseUrl ?? AppConfig.baseUrl}$endpoint',
      );

      final response = await _httpClient.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return FlowStatusResponse.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Submit feedback for a Pro session
  Future<bool> submitFeedback(String rating) async {
    if (_currentSessionId == null || !_isProMode) return false;
    try {
      final url = Uri.parse('${apiBaseUrl ?? AppConfig.baseUrl}/pro-interactive-search/$_currentSessionId/feedback');
      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'rating': rating}),
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Ask the backend AI what it would choose for the current step (Pro Auto Pilot)
  Future<List<String>?> getProStepChoice() async {
    if (_currentSessionId == null || !_isProMode) return null;

    try {
      final url = Uri.parse('${apiBaseUrl ?? AppConfig.baseUrl}/pro-interactive-search/$_currentSessionId/pro_auto_step');
      final response = await _httpClient.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data['selected_option_ids'] as List<dynamic>?;
        if (list != null) {
          return list.map((e) => e.toString()).toList();
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Recalculate package details based on manual additions, removals, or edits.
  Future<bool> recalculateProRecommendation(List<String> packageCodes, {Map<String, double>? customRates, Map<String, String>? customPackageTypes}) async {
    if (_currentSessionId == null) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final url = Uri.parse('${apiBaseUrl ?? AppConfig.baseUrl}/pro-interactive-search/recalculate');
      final body = {
        'session_id': _currentSessionId,
        'package_codes': packageCodes,
        'custom_rates': customRates ?? {},
        'package_types': customPackageTypes ?? {},
      };

      final response = await _httpClient.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _finalRecommendation = FinalPackageRecommendation.fromJson(data);
        _error = null;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Failed to recalculate: ${response.statusCode} - ${response.body}';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// 🧠 AI Learning: Record flow completion signal with full diff.
  void _recordFlowCompleteSignal() {
    if (_query == null || _query!.isEmpty) return;
    final rec = _finalRecommendation;
    if (rec == null) return;

    final finalCodes = <String>[];
    if (rec.selectedPackages.isNotEmpty) {
      for (final pkg in rec.selectedPackages) {
        final code = (pkg['code'] ?? pkg['package_code'] ?? pkg['PACKAGE CODE'] ?? '').toString();
        if (code.isNotEmpty) finalCodes.add(code);
      }
    } else if (rec.mainPackage != null) {
      final code = (rec.mainPackage!['code'] ?? rec.mainPackage!['package_code'] ?? rec.mainPackage!['PACKAGE CODE'] ?? '').toString();
      if (code.isNotEmpty) finalCodes.add(code);
    }
    for (final pkg in rec.implantPackages) {
      final code = (pkg['code'] ?? pkg['package_code'] ?? '').toString();
      if (code.isNotEmpty) finalCodes.add(code);
    }
    for (final pkg in rec.stratificationPackages) {
      final code = (pkg['code'] ?? pkg['package_code'] ?? '').toString();
      if (code.isNotEmpty) finalCodes.add(code);
    }
    for (final pkg in rec.addonPackages) {
      final code = (pkg['code'] ?? pkg['package_code'] ?? '').toString();
      if (code.isNotEmpty) finalCodes.add(code);
    }

    InteractionIntelligenceService.recordSSPComplete(
      query: _query!,
      aiSuggestedCodes: [], // AI suggestions tracked at start
      finalSelectedCodes: finalCodes,
      isPro: _isProMode,
      patientType: _patientType,
      scheme: _currentScheme,
    );
  }

  /// Reset the flow
  void reset() {
    // 🧠 AI Learning: Record abandon signal if flow was active
    if (_query != null && _query!.isNotEmpty && _finalRecommendation == null && _currentStep != null) {
      InteractionIntelligenceService.recordSSPAbandon(
        query: _query!,
        lastStep: _currentStep?.stepNumber ?? 0,
        lastStepName: _currentStep?.stepName,
        isPro: _isProMode,
      );
    }

    _currentSessionId = null;
    _currentStep = null;
    _currentOptions = [];
    _parsedTerms = [];
    _selections = {};
    _error = null;
    _finalRecommendation = null;
    _query = null;
    clearDraftFromPrefs();
    notifyListeners();
  }

  @override
  void dispose() {
    _httpClient.close();
    super.dispose();
  }
}
